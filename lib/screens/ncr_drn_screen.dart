import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/ncr.dart';
import '../state/qms_records_provider.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/qms_charts.dart';
import '../widgets/status_badge.dart';

class NcrDrnScreen extends StatefulWidget {
  const NcrDrnScreen({super.key, required this.drnOnly});

  final bool drnOnly;

  @override
  State<NcrDrnScreen> createState() => _NcrDrnScreenState();
}

class _NcrDrnScreenState extends State<NcrDrnScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _range = '7D';

  ({List<String> labels, List<double> openSeries, List<double> closedSeries})
      _buildTrendSeries(List<NcrRecord> records) {
    final now = DateTime.now();
    if (_range == '7D') {
      final labels = <String>[];
      final openSeries = <double>[];
      final closedSeries = <double>[];
      for (int i = 6; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day).subtract(
          Duration(days: i),
        );
        labels.add(DateFormat('E').format(day));
        final dayRecords = records.where((n) {
          final dt = n.createdAt;
          if (dt == null) return false;
          return dt.year == day.year &&
              dt.month == day.month &&
              dt.day == day.day;
        });
        openSeries.add(
          dayRecords
              .where((n) => n.status != 'Closed' && !n.grnClosed)
              .length
              .toDouble(),
        );
        closedSeries.add(
          dayRecords
              .where((n) => n.status == 'Closed' || n.grnClosed)
              .length
              .toDouble(),
        );
      }
      return (
        labels: labels,
        openSeries: openSeries,
        closedSeries: closedSeries,
      );
    }

    if (_range == '30D') {
      final labels = <String>[];
      final openSeries = <double>[];
      final closedSeries = <double>[];
      for (int i = 4; i >= 0; i--) {
        final end = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: i * 6));
        final start = end.subtract(const Duration(days: 6));
        labels.add(DateFormat('d MMM').format(end));
        final bucket = records.where((n) {
          final dt = n.createdAt;
          if (dt == null) return false;
          return !dt.isBefore(start) && !dt.isAfter(end.add(const Duration(days: 1)));
        });
        openSeries.add(
          bucket
              .where((n) => n.status != 'Closed' && !n.grnClosed)
              .length
              .toDouble(),
        );
        closedSeries.add(
          bucket
              .where((n) => n.status == 'Closed' || n.grnClosed)
              .length
              .toDouble(),
        );
      }
      return (
        labels: labels,
        openSeries: openSeries,
        closedSeries: closedSeries,
      );
    }

    // 'All': group by month (last 5 months)
    final labels = <String>[];
    final openSeries = <double>[];
    final closedSeries = <double>[];
    for (int i = 4; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      labels.add(DateFormat('MMM').format(monthDate));
      final bucket = records.where((n) {
        final dt = n.createdAt;
        if (dt == null) return i == 0;
        return dt.year == monthDate.year && dt.month == monthDate.month;
      });
      openSeries.add(
        bucket
            .where((n) => n.status != 'Closed' && !n.grnClosed)
            .length
            .toDouble(),
      );
      closedSeries.add(
        bucket
            .where((n) => n.status == 'Closed' || n.grnClosed)
            .length
            .toDouble(),
      );
    }
    return (
      labels: labels,
      openSeries: openSeries,
      closedSeries: closedSeries,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QmsRecordsProvider>().loadNcrs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final source = context.select<QmsRecordsProvider, List<NcrRecord>>(
      (p) => widget.drnOnly ? p.drns : p.ncrs,
    );
    final isLoading = context.select<QmsRecordsProvider, bool>(
      (p) => p.isLoadingNcrs,
    );

    final q = _query.trim().toLowerCase();
    final items = q.isEmpty
        ? source
        : source.where((n) {
            return n.ncrNumber.toLowerCase().contains(q) ||
                n.title.toLowerCase().contains(q) ||
                (n.drnNumber?.toLowerCase().contains(q) ?? false) ||
                (n.partNumber?.toLowerCase().contains(q) ?? false) ||
                (n.vendorName?.toLowerCase().contains(q) ?? false) ||
                (n.iirNumber?.toLowerCase().contains(q) ?? false);
          }).toList();

    final title = widget.drnOnly ? 'DRN Register' : 'NCR Register';
    final subtitle = widget.drnOnly
        ? 'Defect Rejection Notices'
        : 'Non-Conformance Reports';

    final showEmptyOrLoading = items.isEmpty;
    final itemCount = 1 + (showEmptyOrLoading ? 1 : items.length);

    final openCount =
        source.where((n) => n.status != 'Closed' && !n.grnClosed).length;
    final closedCount = source.length - openCount;
    final totalRejected =
        source.fold<int>(0, (sum, n) => sum + n.rejectedQty);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => context.read<QmsRecordsProvider>().loadNcrs(),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '$subtitle · ${items.length} records',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // NCR Trend Card inspired by Reference #2
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Open / Active',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '$openCount',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Rejected Qty',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '$totalRejected',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$closedCount closed',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.greenSuccess,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Trend (tap point for count)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                children: ['7D', '30D', 'All'].map((r) {
                                  final selected = _range == r;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: PressScale(
                                      scale: 0.95,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(999),
                                        onTap: () => setState(() => _range = r),
                                        child: AnimatedContainer(
                                          duration: AppMotion.resolve(
                                            context,
                                            AppMotion.fast,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? AppTheme.indigoAccent
                                                : const Color(0xFFF1F5F9),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            r,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: selected
                                                  ? Colors.white
                                                  : AppTheme.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Builder(
                            builder: (context) {
                              final trend = _buildTrendSeries(source);
                              return AnimatedSwitcher(
                                duration: AppMotion.resolve(
                                  context,
                                  AppMotion.normal,
                                ),
                                child: QualityTrendChart(
                                  key: ValueKey(_range),
                                  height: 92,
                                  enablePointTooltip: true,
                                  labels: trend.labels,
                                  seriesA: trend.openSeries,
                                  seriesB: trend.closedSeries,
                                  colorA: const Color(0xFF4F46E5),
                                  colorB: const Color(0xFF16A34A),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search $title',
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            }

            if (showEmptyOrLoading) {
              if (isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.report_gmailerrorred_outlined,
                        size: 40,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No records in $title.',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            }

            final ncr = items[index - 1];
            return Card(
              key: ValueKey('${widget.drnOnly ? 'drn' : 'ncr'}-${ncr.id}'),
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _showDetailSheet(context, ncr),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: widget.drnOnly && ncr.drnNumber != null
                                ? ncr.drnNumber!
                                : ncr.ncrNumber,
                            backgroundColor: const Color(0xFFFEE2E2),
                            foregroundColor: AppTheme.redDanger,
                          ),
                          StatusBadge(
                            label: widget.drnOnly && ncr.drnStatus != null
                                ? ncr.drnStatus!
                                : ncr.status,
                            backgroundColor: const Color(0xFFE0E7FF),
                            foregroundColor: AppTheme.indigoDark,
                          ),
                          if (ncr.iirNumber != null && ncr.iirNumber!.isNotEmpty)
                            StatusBadge(
                              label: ncr.iirNumber!,
                              backgroundColor: const Color(0xFFECFEFF),
                              foregroundColor: AppTheme.tealDark,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ncr.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ncr.vendorName ?? '-'} · Rejected ${ncr.rejectedQty} / ${ncr.sampledQty}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      if (ncr.managerDecision != null &&
                          ncr.managerDecision!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          ncr.managerDecision!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showDetailSheet(BuildContext context, NcrRecord ncr) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              ncr.ncrNumber,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.redDanger,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ncr.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            const Divider(height: 24),
            _DetailRow('Status', ncr.status),
            if (ncr.drnNumber != null && ncr.drnNumber!.isNotEmpty)
              _DetailRow('DRN Number', '${ncr.drnNumber} (${ncr.drnStatus ?? ''})'),
            _DetailRow('Part', '${ncr.partName ?? '-'} (${ncr.partNumber ?? '-'})'),
            _DetailRow('Vendor', ncr.vendorName ?? '-'),
            _DetailRow('GRN / IIR', '${ncr.grnNumber ?? '-'} · ${ncr.iirNumber ?? '-'}'),
            _DetailRow(
              'Quantities',
              'Received ${ncr.receivedQty} · Accepted ${ncr.acceptedQty} · Rejected ${ncr.rejectedQty}',
            ),
            if (ncr.invoiceNumber != null && ncr.invoiceNumber!.isNotEmpty)
              _DetailRow('Invoice / PO', '${ncr.invoiceNumber} / ${ncr.poNumber ?? '-'}'),
            if (ncr.rejections.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Rejection Reasons',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 6),
              for (final r in ncr.rejections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• ${r.reason} (Qty: ${r.qty})'),
                ),
            ],
            if (ncr.managerDecision != null &&
                ncr.managerDecision!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _DetailRow('Manager Decision', ncr.managerDecision!),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

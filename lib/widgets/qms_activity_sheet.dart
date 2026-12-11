import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/ncr.dart';
import '../models/task.dart';
import '../state/qms_records_provider.dart';
import '../state/task_provider.dart';
import 'motion_widgets.dart';

/// QMS Recent Activity modal sheet inspired by Reference #4.
/// Derived strictly from live/cached Task and NCR records.
class QmsActivitySheet extends StatefulWidget {
  const QmsActivitySheet({super.key});

  @override
  State<QmsActivitySheet> createState() => _QmsActivitySheetState();
}

class _QmsActivitySheetState extends State<QmsActivitySheet> {
  String _filter = 'All';
  final Set<String> _expandedIds = {};
  int? _knownEntryCount;
  bool _hasNewActivity = false;

  @override
  Widget build(BuildContext context) {
    final tasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    final ncrs =
        context.select<QmsRecordsProvider, List<NcrRecord>>((p) => p.ncrs);

    final inProgressCount =
        tasks.where((t) => t.status == 'In Progress').length;
    final reviewCount = tasks.where((t) => t.status == 'Review').length;
    final completeCount = tasks.where((t) => t.status == 'Complete').length;

    final entries = <_ActivityEntry>[
      for (final t in tasks)
        _ActivityEntry(
          id: 'task-${t.id}',
          tag: t.status.toUpperCase(),
          tagBg: t.status == 'Complete'
              ? const Color(0xFFDCFCE7)
              : t.status == 'Review'
                  ? const Color(0xFFFEF3C7)
                  : const Color(0xFFEDE9FE),
          tagFg: t.status == 'Complete'
              ? AppTheme.greenSuccess
              : t.status == 'Review'
                  ? const Color(0xFFB45309)
                  : AppTheme.indigoDark,
          title: '[${t.taskCode}] ${t.title}',
          metaLeft: t.reference.isNotEmpty ? t.reference : t.category,
          metaRight: t.assignedToName ?? 'Unassigned',
          detail: t.subtitle.isNotEmpty
              ? t.subtitle
              : '${t.category} · Priority: ${t.priority}',
          categoryKey: t.status,
          sortTime: t.updatedAt ?? t.createdAt ?? DateTime(2026),
        ),
      for (final n in ncrs)
        _ActivityEntry(
          id: 'ncr-${n.id}',
          tag: 'NCR',
          tagBg: const Color(0xFFFEE2E2),
          tagFg: AppTheme.redDanger,
          title: '[${n.ncrNumber}] ${n.title}',
          metaLeft: n.drnNumber ?? n.status,
          metaRight: n.vendorName ?? '-',
          detail: 'Status: ${n.status} · Rejected Qty: ${n.rejectedQty}',
          categoryKey: 'NCR',
          sortTime: n.updatedAt ?? n.createdAt ?? DateTime(2026),
        ),
    ]..sort((a, b) => b.sortTime.compareTo(a.sortTime));

    final filtered = _filter == 'All'
        ? entries
        : entries.where((e) => e.categoryKey == _filter).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        if (_knownEntryCount == null) {
          _knownEntryCount = entries.length;
        } else if (entries.length > _knownEntryCount!) {
          _knownEntryCount = entries.length;
          if (scrollController.hasClients && scrollController.offset > 24) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_hasNewActivity) {
                setState(() => _hasNewActivity = true);
              }
            });
          }
        }

        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Stack(
            children: [
              ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'QMS Activity Log',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        label: '${tasks.length} Tasks',
                        bg: const Color(0xFFEDE9FE),
                        fg: AppTheme.indigoDark,
                        selected: _filter == 'All',
                        onTap: () => setState(() => _filter = 'All'),
                      ),
                      _FilterPill(
                        label: '$inProgressCount In Progress',
                        bg: const Color(0xFFE0F2FE),
                        fg: const Color(0xFF0369A1),
                        selected: _filter == 'In Progress',
                        onTap: () => setState(() => _filter = 'In Progress'),
                      ),
                      _FilterPill(
                        label: '$reviewCount In Review',
                        bg: const Color(0xFFFEF3C7),
                        fg: const Color(0xFFB45309),
                        selected: _filter == 'Review',
                        onTap: () => setState(() => _filter = 'Review'),
                      ),
                      _FilterPill(
                        label: '$completeCount Completed',
                        bg: const Color(0xFFDCFCE7),
                        fg: AppTheme.greenSuccess,
                        selected: _filter == 'Complete',
                        onTap: () => setState(() => _filter = 'Complete'),
                      ),
                      _FilterPill(
                        label: '${ncrs.length} NCRs',
                        bg: const Color(0xFFFEE2E2),
                        fg: AppTheme.redDanger,
                        selected: _filter == 'NCR',
                        onTap: () => setState(() => _filter = 'NCR'),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No activity for this filter.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      ),
                    )
                  else
                    for (final item in filtered.take(25))
                      _ActivityTimelineItem(
                        item: item,
                        expanded: _expandedIds.contains(item.id),
                        onToggle: () {
                          setState(() {
                            if (_expandedIds.contains(item.id)) {
                              _expandedIds.remove(item.id);
                            } else {
                              _expandedIds.add(item.id);
                            }
                          });
                        },
                      ),
                ],
              ),
              if (_hasNewActivity)
                Positioned(
                  top: 14,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: PressScale(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _hasNewActivity = false);
                          if (scrollController.hasClients) {
                            scrollController.animateTo(
                              0,
                              duration: AppMotion.resolve(
                                context,
                                AppMotion.normal,
                              ),
                              curve: Curves.easeOutCubic,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.indigoAccent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_upward, size: 15),
                        label: const Text(
                          'New activity',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.bg,
    required this.fg,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.96,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.resolve(context, AppMotion.fast),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: selected ? Border.all(color: fg, width: 1.5) : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityTimelineItem extends StatelessWidget {
  const _ActivityTimelineItem({
    required this.item,
    required this.expanded,
    required this.onToggle,
  });

  final _ActivityEntry item;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: item.tagBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.tag,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: item.tagFg,
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0.0,
                  duration: AppMotion.resolve(context, AppMotion.fast),
                  child: const Icon(
                    Icons.expand_more,
                    size: 18,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              item.title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.metaLeft,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                Text(
                  item.metaRight,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: AppMotion.resolve(context, AppMotion.fast),
              curve: Curves.easeOutCubic,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.detail}\nUpdated: ${DateFormat('dd MMM yyyy, hh:mm a').format(item.sortTime)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
          ],
        ),
      ),
    );
  }
}

class _ActivityEntry {
  const _ActivityEntry({
    required this.id,
    required this.tag,
    required this.tagBg,
    required this.tagFg,
    required this.title,
    required this.metaLeft,
    required this.metaRight,
    required this.detail,
    required this.categoryKey,
    required this.sortTime,
  });

  final String id;
  final String tag;
  final Color tagBg;
  final Color tagFg;
  final String title;
  final String metaLeft;
  final String metaRight;
  final String detail;
  final String categoryKey;
  final DateTime sortTime;
}

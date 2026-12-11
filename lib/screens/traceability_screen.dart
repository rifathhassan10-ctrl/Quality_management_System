import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/ncr.dart';
import '../models/task.dart';
import '../state/qms_records_provider.dart';
import '../state/task_provider.dart';
import '../widgets/status_badge.dart';
import 'iir_screen.dart';

/// End-to-end Lot Traceability chain (Task -> IIR -> NCR -> DRN/GRN)
/// derived from existing `/api/tasks` and `/api/ncrs` records.
class TraceabilityScreen extends StatefulWidget {
  const TraceabilityScreen({super.key});

  @override
  State<TraceabilityScreen> createState() => _TraceabilityScreenState();
}

class _TraceabilityScreenState extends State<TraceabilityScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TaskProvider>().loadTasks();
      context.read<QmsRecordsProvider>().loadNcrs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    final ncrs =
        context.select<QmsRecordsProvider, List<NcrRecord>>((p) => p.ncrs);

    final ncrsByTaskId = <String, List<NcrRecord>>{};
    for (final n in ncrs) {
      if (n.taskId != null && n.taskId!.isNotEmpty) {
        ncrsByTaskId.putIfAbsent(n.taskId!, () => []).add(n);
      }
    }

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? tasks
        : tasks.where((t) {
            final linked = ncrsByTaskId[t.id] ?? const [];
            final ncrMatch = linked.any(
              (n) =>
                  n.ncrNumber.toLowerCase().contains(q) ||
                  (n.drnNumber?.toLowerCase().contains(q) ?? false) ||
                  (n.grnNumber?.toLowerCase().contains(q) ?? false),
            );
            return ncrMatch ||
                t.title.toLowerCase().contains(q) ||
                t.taskCode.toLowerCase().contains(q) ||
                t.reference.toLowerCase().contains(q) ||
                (t.serialNumber?.toLowerCase().contains(q) ?? false);
          }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            context.read<TaskProvider>().loadTasks(),
            context.read<QmsRecordsProvider>().loadNcrs(),
          ]);
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          itemCount: 1 + (filtered.isEmpty ? 1 : filtered.length),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lot Traceability',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    'Task → IIR → NCR → DRN / GRN chain · ${filtered.length} lots',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search Task, IIR, Serial, NCR, or DRN',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            }

            if (filtered.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No traceability records match your search.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              );
            }

            final task = filtered[index - 1];
            final linkedNcrs = ncrsByTaskId[task.id] ?? const [];

            return Card(
              key: ValueKey('trace-${task.id}'),
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => IirScreen(task: task)),
                  );
                },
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
                            label: task.taskCode,
                            backgroundColor: const Color(0xFFF1F5F9),
                            foregroundColor: AppTheme.textPrimary,
                          ),
                          if (task.reference.isNotEmpty)
                            StatusBadge(
                              label: task.reference,
                              backgroundColor: const Color(0xFFECFEFF),
                              foregroundColor: AppTheme.tealDark,
                            ),
                          StatusBadge.taskStatus(task.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        task.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (task.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      if (linkedNcrs.isNotEmpty) ...[
                        const Divider(height: 18),
                        for (final n in linkedNcrs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '↳ ${n.ncrNumber} (${n.status})'
                              '${n.drnNumber != null && n.drnNumber!.isNotEmpty ? ' → ${n.drnNumber}' : ''}'
                              '${n.grnNumber != null && n.grnNumber!.isNotEmpty ? ' · ${n.grnNumber}' : ''}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.indigoDark,
                              ),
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
}

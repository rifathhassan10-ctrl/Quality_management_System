import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/ncr.dart';
import '../models/task.dart';
import '../state/auth_provider.dart';
import '../state/qms_records_provider.dart';
import '../state/task_provider.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/status_badge.dart';
import 'iir_screen.dart';

/// Approvals screen inspired by References #8 and #9.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  int _tabIndex = 0; // 0: Pending, 1: Approved/Closed
  int _categoryIndex = 0; // 0: Task, 1: NCR, 2: DRN
  final Set<String> _expandedIds = {};
  final Set<String> _recentlyApprovedIds = {};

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
  Widget build(BuildContext context) {
    final canApprove =
        context.select<AuthProvider, bool>((a) => a.permissions.canApprove);
    final allTasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    final allNcrs =
        context.select<QmsRecordsProvider, List<NcrRecord>>((p) => p.ncrs);

    final pendingTasks = allTasks.where((x) => x.status == 'Review').toList();
    final approvedTasks =
        allTasks.where((x) => x.status == 'Complete').toList();

    final pendingNcrs =
        allNcrs.where((n) => n.status != 'Closed' && !n.grnClosed).toList();
    final closedNcrs =
        allNcrs.where((n) => n.status == 'Closed' || n.grnClosed).toList();

    final pendingDrns = pendingNcrs.where((n) => n.hasDrn).toList();
    final closedDrns = closedNcrs.where((n) => n.hasDrn).toList();

    final totalPending = pendingTasks.length + pendingNcrs.length;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<TaskProvider>().loadTasks(),
          context.read<QmsRecordsProvider>().loadNcrs(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Gradient Hero Header (Ref #9)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (totalPending > 0) ...[
                        const PulseDot(color: Colors.white, size: 7),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        '$totalPending pending',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'QC Approvals',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Review and approve pending tasks, NCRs, and DRNs.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // 1. Task / 2. NCR / 3. DRN pills (Ref #8)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _TypePill(
                  label: '1. Task (${pendingTasks.length})',
                  selected: _categoryIndex == 0,
                  onTap: () => setState(() => _categoryIndex = 0),
                ),
                const SizedBox(width: 8),
                _TypePill(
                  label: '2. NCR (${pendingNcrs.length})',
                  selected: _categoryIndex == 1,
                  onTap: () => setState(() => _categoryIndex = 1),
                ),
                const SizedBox(width: 8),
                _TypePill(
                  label: '3. DRN (${pendingDrns.length})',
                  selected: _categoryIndex == 2,
                  onTap: () => setState(() => _categoryIndex = 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Pending vs Approved / Closed toggle (Ref #8 & #9)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.isDark(context)
                  ? AppTheme.darkCardBg.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Row(
              children: [
                _AnimatedTabButton(
                  label: 'Pending',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                const SizedBox(width: 4),
                _AnimatedTabButton(
                  label: 'Approved / Closed',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: AppMotion.resolve(context, AppMotion.fast),
            child: KeyedSubtree(
              key: ValueKey('$_categoryIndex-$_tabIndex'),
              child: _categoryIndex == 0
                  ? _buildTaskList(
                      context,
                      _tabIndex == 0 ? pendingTasks : approvedTasks,
                      canApprove: canApprove && _tabIndex == 0,
                    )
                  : _categoryIndex == 1
                      ? _buildNcrList(_tabIndex == 0 ? pendingNcrs : closedNcrs)
                      : _buildNcrList(_tabIndex == 0 ? pendingDrns : closedDrns),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(
    BuildContext context,
    List<InspectionTask> list, {
    required bool canApprove,
  }) {
    if (list.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No tasks in this category.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final task in list)
          Card(
            key: ValueKey(task.id),
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() {
                  if (_expandedIds.contains(task.id)) {
                    _expandedIds.remove(task.id);
                  } else {
                    _expandedIds.add(task.id);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _recentlyApprovedIds.contains(task.id)
                            ? const AnimatedSubmittedBadge(label: 'Approved')
                            : StatusBadge.taskStatus(task.status),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              task.taskCode,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.indigoDark,
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: _expandedIds.contains(task.id) ? 0.5 : 0.0,
                              duration: AppMotion.resolve(
                                context,
                                AppMotion.fast,
                              ),
                              child: const Icon(
                                Icons.expand_more,
                                size: 18,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    if (task.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    AnimatedSize(
                      duration: AppMotion.resolve(context, AppMotion.fast),
                      curve: Curves.easeOutCubic,
                      child: _expandedIds.contains(task.id)
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Category: ${task.category} · Priority: ${task.priority}\n'
                                  'Inspector: ${task.assignedToName ?? 'Unassigned'} · Due: ${task.dueDate ?? 'TBD'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PressScale(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  AppMotion.slideRoute(IirScreen(task: task)),
                                );
                              },
                              child: const Text('Inspect IIR'),
                            ),
                          ),
                        ),
                        if (canApprove) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: PressScale(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.navyPrimary,
                                ),
                                onPressed: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  try {
                                    await context
                                        .read<TaskProvider>()
                                        .updateTaskStatus(task.id, 'Complete');
                                    if (mounted) {
                                      setState(() {
                                        _recentlyApprovedIds.add(task.id);
                                      });
                                    }
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text('Task approved'),
                                      ),
                                    );
                                  } catch (e) {
                                    messenger.showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.verified_user_outlined,
                                  size: 17,
                                ),
                                label: const Text('Verify Task'),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNcrList(List<NcrRecord> list) {
    if (list.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No NCR/DRN items in this category.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final ncr in list)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(
                ncr.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text('${ncr.ncrNumber} · ${ncr.vendorName ?? '-'}'),
              trailing: StatusBadge(
                label: ncr.drnNumber ?? ncr.status,
                backgroundColor: const Color(0xFFFEF3C7),
                foregroundColor: const Color(0xFFB45309),
              ),
            ),
          ),
      ],
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.96,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.resolve(context, AppMotion.fast),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.indigoAccent
                : AppTheme.isDark(context)
                    ? AppTheme.darkCardBg.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? AppTheme.indigoAccent
                  : AppTheme.borderColor(context),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppTheme.primaryText(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedTabButton extends StatelessWidget {
  const _AnimatedTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PressScale(
        scale: 0.97,
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.resolve(context, AppMotion.fast),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppTheme.indigoAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Colors.white
                      : AppTheme.secondaryText(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/ncr.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../state/auth_provider.dart';
import '../state/qms_records_provider.dart';
import '../state/task_provider.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/qms_activity_sheet.dart';
import '../widgets/qms_charts.dart';
import 'calendar_screen.dart';
import 'iir_screen.dart';

/// Dashboard inspired by Reference #1 & #4, wired to live Task & NCR data.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateSection,
  });

  final ValueChanged<String> onNavigateSection;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, AppUser?>((a) => a.currentUser);
    final tasks = context.select<TaskProvider, List<InspectionTask>>(
      (t) => t.tasks,
    );
    final ncrs =
        context.select<QmsRecordsProvider, List<NcrRecord>>((p) => p.ncrs);
    final isLoading = context.select<TaskProvider, bool>((t) => t.isLoading);

    if (user == null) return const SizedBox.shrink();
    final perms = user.permissions;

    final activeTasks = tasks.where((t) => t.status != 'Complete').length;
    final inProgress = tasks.where((t) => t.status == 'In Progress').length;
    final toDo = tasks.where((t) => t.status == 'To Do').length;
    final complete = tasks.where((t) => t.status == 'Complete').length;

    final openNcrs =
        ncrs.where((n) => n.status != 'Closed' && !n.grnClosed).length;
    final drnCount = ncrs.where((n) => n.hasDrn).length;
    final closedNcrs =
        ncrs.where((n) => n.status == 'Closed' || n.grnClosed).length;
    final dirCount = tasks.where((t) => t.isDeviceInspection).length;

    final totalTracked = tasks.length + ncrs.length;
    final resolvedCount = complete + closedNcrs;
    final resolutionPct =
        totalTracked > 0 ? (resolvedCount / totalTracked) * 100.0 : 0.0;

    final firstName = user.name.split(' ').first;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<TaskProvider>().loadTasks(),
          context.read<QmsRecordsProvider>().loadNcrs(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Greeting Hero Card (Ref #1)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppTheme.isDark(context)
                    ? const [Color(0xFF1E293B), Color(0xFF2E2252)]
                    : const [Color(0xFFDBEAFE), Color(0xFFEDE9FE)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.isDark(context)
                    ? AppTheme.darkBorder
                    : Colors.white.withValues(alpha: 0.8),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_greeting()}, $firstName 👋',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.isDark(context)
                        ? AppTheme.darkTextPrimary
                        : AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${user.role.label} · Here's your quality overview.",
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (isLoading && tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // 2x2 KPI Cards (Ref #1)
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FadeSlideIn(
                      delay: Duration.zero,
                      child: PressScale(
                        child: _KpiCard(
                          width: cardWidth,
                          icon: Icons.warning_amber_rounded,
                          iconBg: const Color(0xFFFEE2E2),
                          iconColor: AppTheme.redDanger,
                          value: '$openNcrs',
                          title: 'NCRs Needing CAPA',
                          subtitle: '$closedNcrs closed / verified',
                          onTap: () => onNavigateSection('ncrRegister'),
                        ),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 40),
                      child: PressScale(
                        child: _KpiCard(
                          width: cardWidth,
                          icon: Icons.assignment_outlined,
                          iconBg: const Color(0xFFDBEAFE),
                          iconColor: const Color(0xFF2563EB),
                          value: '$activeTasks',
                          title: 'Active QC Tasks',
                          subtitle: '$inProgress in inspection · $toDo to do',
                          onTap: () => onNavigateSection('taskManager'),
                        ),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 80),
                      child: PressScale(
                        child: _KpiCard(
                          width: cardWidth,
                          icon: Icons.description_outlined,
                          iconBg: const Color(0xFFFEF3C7),
                          iconColor: const Color(0xFFD97706),
                          value: '$drnCount',
                          title: 'DRNs / Deviations',
                          subtitle: 'Defect rejection notices',
                          onTap: () => onNavigateSection('drnRegister'),
                        ),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: PressScale(
                        child: _KpiCard(
                          width: cardWidth,
                          icon: Icons.fact_check_outlined,
                          iconBg: const Color(0xFFEDE9FE),
                          iconColor: AppTheme.indigoAccent,
                          value: '$dirCount',
                          title: 'Device Inspections (DIR)',
                          subtitle: '$complete completed total',
                          onTap: () => onNavigateSection('dirRegister'),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            // Quality Performance Trend Chart (Ref #1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.bar_chart_rounded,
                                size: 19,
                                color: AppTheme.navyPrimary,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Quality Performance',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'This Week',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    QualityTrendChart(
                      labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
                      seriesA: [
                        toDo.toDouble(),
                        inProgress.toDouble(),
                        (tasks.length * 0.4).clamp(1, 20),
                        (complete + 1).toDouble(),
                        resolvedCount.toDouble(),
                      ],
                      colorA: const Color(0xFF2563EB),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // NCR & CAPA Pipeline Card (Ref #1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'NCR & CAPA Pipeline',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$closedNcrs/${ncrs.length} Resolved',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.greenSuccess,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0.0,
                          end: ncrs.isEmpty ? 0.0 : closedNcrs / ncrs.length,
                        ),
                        duration: AppMotion.resolve(context, AppMotion.medium),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: const Color(0xFFE2E8F0),
                          color: AppTheme.indigoAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _MiniCount(label: 'CAPA Due', value: '$openNcrs'),
                        const SizedBox(width: 8),
                        _MiniCount(
                          label: 'Review',
                          value:
                              '${tasks.where((t) => t.status == 'Review').length}',
                        ),
                        const SizedBox(width: 8),
                        _MiniCount(label: 'DRN', value: '$drnCount'),
                        const SizedBox(width: 8),
                        _MiniCount(label: 'Closed', value: '$closedNcrs'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => onNavigateSection('ncrRegister'),
                        child: const Text('Open NCR Register ↗'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Resolution Rate + Upcoming Activities (Ref #1 & #4 & #7)
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 340;
                final gaugeCard = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resolution Rate',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: ResolutionArcGauge(percentage: resolutionPct),
                        ),
                      ],
                    ),
                  ),
                );
                final activityCard = Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const QmsActivitySheet(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Flexible(
                                child: Text(
                                  'Recent Activity',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const CalendarScreen(),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 18,
                                  color: AppTheme.indigoAccent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (tasks.isEmpty)
                            const Text(
                              'No recent activity',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                              ),
                            )
                          else
                            for (final t in tasks.take(3))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        color: AppTheme.indigoAccent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        t.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                );

                if (stacked) {
                  return Column(
                    children: [
                      gaugeCard,
                      const SizedBox(height: 10),
                      activityCard,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: gaugeCard),
                    const SizedBox(width: 10),
                    Expanded(child: activityCard),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Modules & Registers',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _ModuleTile(
              icon: Icons.assignment_outlined,
              title: 'Task Manager',
              subtitle: perms.taskManagerSummary,
              onTap: () => onNavigateSection('taskManager'),
            ),
            if (perms.canViewIirRegister)
              _ModuleTile(
                icon: Icons.inventory_2_outlined,
                title: 'IIR Register',
                subtitle: 'Inward Inspection Register',
                onTap: () => onNavigateSection('iirRegister'),
              ),
            if (perms.canViewFirRegister)
              _ModuleTile(
                icon: Icons.verified_outlined,
                title: 'FIR Register',
                subtitle: 'Final Inspection Register',
                onTap: () => onNavigateSection('firRegister'),
              ),
            if (perms.canViewVirRegister)
              _ModuleTile(
                icon: Icons.factory_outlined,
                title: 'VIR Register',
                subtitle: 'Vendor-line Inspection Register',
                onTap: () => onNavigateSection('virRegister'),
              ),
            if (perms.canViewDispatchRegister)
              _ModuleTile(
                icon: Icons.local_shipping_outlined,
                title: 'Dispatch Register',
                subtitle: 'Completed & Dispatch-ready records',
                onTap: () => onNavigateSection('dispatchRegister'),
              ),
            if (perms.canViewDir)
              _ModuleTile(
                icon: Icons.fact_check_outlined,
                title: 'DIR',
                subtitle: 'Device & Deviation Inspection Register',
                onTap: () => onNavigateSection('dirRegister'),
              ),
            _ModuleTile(
              icon: Icons.report_gmailerrorred_outlined,
              title: 'NCR Register',
              subtitle: perms.canWorkNcrs
                  ? 'Non-Conformance Reports, CAPA & Disposition'
                  : 'View Non-Conformance Reports',
              onTap: () => onNavigateSection('ncrRegister'),
            ),
            _ModuleTile(
              icon: Icons.assignment_late_outlined,
              title: 'DRN Register',
              subtitle: 'Defect Rejection Notices',
              onTap: () => onNavigateSection('drnRegister'),
            ),
            if (perms.canViewApprovals)
              _ModuleTile(
                icon: Icons.approval_outlined,
                title: 'Approvals',
                subtitle: 'Review Tasks, NCRs, DRNs & GRN closure',
                onTap: () => onNavigateSection('approvals'),
              ),
            if (perms.canViewTraceability)
              _ModuleTile(
                icon: Icons.account_tree_outlined,
                title: 'Lot Traceability',
                subtitle: 'End-to-end Task → IIR → NCR → DRN chain',
                onTap: () => onNavigateSection('traceability'),
              ),
            if (perms.canAccessComplaints)
              _ModuleTile(
                icon: Icons.support_agent_outlined,
                title: 'Field Complaints',
                subtitle: 'Register and track customer field complaints',
                onTap: () => onNavigateSection('complaints'),
              ),
            if (tasks.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Jump Back Into Inspection',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  title: Text(
                    tasks.first.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${tasks.first.taskCode} · ${tasks.first.status}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IirScreen(task: tasks.first),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.width,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 18, color: iconColor),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppTheme.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                int.tryParse(value) != null
                    ? AnimatedCounter(
                        value: int.parse(value),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryText(context),
                        ),
                      )
                    : Text(
                        value,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryText(context),
                        ),
                      ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniCount extends StatelessWidget {
  const _MiniCount({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.indigoAccent.withValues(alpha: 0.12),
          child: Icon(icon, color: AppTheme.indigoAccent, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

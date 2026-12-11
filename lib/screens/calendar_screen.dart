import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/task.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../widgets/animated_app_background.dart';
import '../widgets/motion_widgets.dart';
import 'create_task_wizard_screen.dart';
import 'iir_screen.dart';

/// Monthly Inspection Schedule / Calendar screen matching the uploaded reference.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _accentOrange = Color(0xFFF5820D);
  static const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  int _monthDirection = 1;
  bool _viewAll = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    setState(() {
      _monthDirection = delta >= 0 ? 1 : -1;
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    });
  }

  List<DateTime?> _buildMonthCells(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Mo = 1 -> 0 blanks
    final cells = <DateTime?>[
      for (int i = 0; i < leadingBlanks; i++) null,
      for (int d = 1; d <= daysInMonth; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  Color _accentForTask(InspectionTask task) {
    if (task.status == 'Complete') return const Color(0xFF10B981);
    if (task.status == 'Review') return const Color(0xFF7C3AED);
    if (task.priority == 'High' || task.priority == 'Critical') {
      return _accentOrange;
    }
    return AppTheme.indigoAccent;
  }

  IconData _iconForTask(InspectionTask task) {
    if (task.isDeviceInspection) return Icons.memory_outlined;
    if (task.category.contains('Vendor')) return Icons.factory_outlined;
    return Icons.assignment_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final tasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    final canCreate = context.select<AuthProvider, bool>(
      (a) => a.permissions.canCreateTasks,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    // Index tasks by yyyy-MM-dd for dot indicators
    final Map<String, List<InspectionTask>> tasksByDate = {};
    for (final t in tasks) {
      final d = t.dueDate;
      if (d != null && d.length >= 10) {
        final key = d.substring(0, 10);
        (tasksByDate[key] ??= []).add(t);
      }
    }

    final sorted = List<InspectionTask>.from(tasks)
      ..sort((a, b) {
        final da = a.dueDate ?? '9999-12-31';
        final db = b.dueDate ?? '9999-12-31';
        return da.compareTo(db);
      });

    final dayTasks = sorted
        .where((t) => t.dueDate != null && t.dueDate!.startsWith(selectedStr))
        .toList();
    final upcoming = _viewAll
        ? sorted
        : (dayTasks.isNotEmpty ? dayTasks : sorted);

    final cells = _buildMonthCells(_focusedMonth);
    final monthKey = '${_focusedMonth.year}-${_focusedMonth.month}';

    return AnimatedAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Inspection Schedule'),
        ),
        floatingActionButton: canCreate
            ? PressScale(
                scale: 0.94,
                child: FloatingActionButton(
                  backgroundColor: _accentOrange,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      AppMotion.slideRoute(const CreateTaskWizardScreen()),
                    );
                  },
                  child: const Icon(Icons.add, size: 26),
                ),
              )
            : null,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
          children: [
            // Header: "My Schedule" + Month Year + < > circular buttons
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Schedule',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MMMM yyyy').format(_focusedMonth),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryText(context),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _MonthNavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => _changeMonth(-1),
                ),
                const SizedBox(width: 8),
                _MonthNavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: () => _changeMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Full Monthly Calendar Card
            Container(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              decoration: BoxDecoration(
                color: AppTheme.isDark(context)
                    ? AppTheme.darkCardBg.withValues(alpha: 0.96)
                    : Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.borderColor(context)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: AppTheme.isDark(context) ? 0.28 : 0.05,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: _weekdays
                        .map(
                          (w) => Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  w,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: AppMotion.resolve(context, AppMotion.normal),
                    transitionBuilder: (child, animation) {
                      if (MediaQuery.disableAnimationsOf(context)) {
                        return child;
                      }
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(0.08 * _monthDirection, 0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: GridView.builder(
                      key: ValueKey(monthKey),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cells.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 2,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        final day = cells[index];
                        if (day == null) return const SizedBox.shrink();

                        final dayKey = DateFormat('yyyy-MM-dd').format(day);
                        final isSelected = dayKey == selectedStr;
                        final isPast = day.isBefore(today);
                        final dayEvents = tasksByDate[dayKey] ?? const [];
                        final dotColor = dayEvents.isNotEmpty
                            ? _accentForTask(dayEvents.first)
                            : null;

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() {
                            _selectedDate = day;
                            _viewAll = false;
                          }),
                          child: Center(
                            child: AnimatedContainer(
                              duration:
                                  AppMotion.resolve(context, AppMotion.fast),
                              curve: Curves.easeOutCubic,
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _accentOrange
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: _accentOrange.withValues(
                                            alpha: 0.32,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${day.day}',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : (isPast
                                                ? AppTheme.mutedText(context)
                                                    .withValues(alpha: 0.45)
                                                : AppTheme.primaryText(
                                                    context,
                                                  )),
                                      ),
                                    ),
                                  ),
                                  if (dotColor != null && !isSelected)
                                    Container(
                                      margin: const EdgeInsets.only(top: 2),
                                      width: 4.5,
                                      height: 4.5,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Upcoming header + View all
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Upcoming',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD97706),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _viewAll = !_viewAll),
                  child: Text(
                    _viewAll ? 'Selected day' : 'View all',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: AppMotion.resolve(context, AppMotion.fast),
              child: upcoming.isEmpty
                  ? Card(
                      key: ValueKey('empty-$selectedStr-$_viewAll'),
                      child: const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No scheduled inspections found.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  : Column(
                      key: ValueKey('list-$selectedStr-$_viewAll'),
                      children: [
                        for (int i = 0; i < upcoming.length; i++)
                          FadeSlideIn(
                            delay: Duration(
                              milliseconds: math.min(i * 35, 160),
                            ),
                            child: _ScheduleTaskCard(
                              task: upcoming[i],
                              accentColor: _accentForTask(upcoming[i]),
                              icon: _iconForTask(upcoming[i]),
                              onTap: () {
                                Navigator.of(context).push(
                                  AppMotion.slideRoute(
                                    IirScreen(task: upcoming[i]),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.92,
      child: Material(
        color: AppTheme.isDark(context)
            ? AppTheme.darkCardBg.withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.94),
        shape: CircleBorder(
          side: BorderSide(color: AppTheme.borderColor(context)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 20, color: AppTheme.primaryText(context)),
          ),
        ),
      ),
    );
  }
}

class _ScheduleTaskCard extends StatelessWidget {
  const _ScheduleTaskCard({
    required this.task,
    required this.accentColor,
    required this.icon,
    required this.onTap,
  });

  final InspectionTask task;
  final Color accentColor;
  final IconData icon;
  final VoidCallback onTap;

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return 'TBD';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('E, d MMM').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppTheme.isDark(context)
              ? AppTheme.darkCardBg.withValues(alpha: 0.96)
              : Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: AppTheme.isDark(context) ? 0.25 : 0.04,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(16),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, size: 20, color: accentColor),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppTheme.primaryText(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                task.assignedToName ?? task.taskCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              task.status,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDate(task.dueDate),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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

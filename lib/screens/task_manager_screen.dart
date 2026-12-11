import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/role.dart';
import '../models/task.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/task_card.dart';
import 'create_task_wizard_screen.dart';
import 'iir_screen.dart';

/// Task Manager inspired by Reference #5:
/// Search bar + "+ Add Task" action in header (instead of menu dots).
class TaskManagerScreen extends StatefulWidget {
  const TaskManagerScreen({super.key});

  @override
  State<TaskManagerScreen> createState() => _TaskManagerScreenState();
}

class _TaskManagerScreenState extends State<TaskManagerScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final permissions =
        context.select<AuthProvider, RolePermissions>((a) => a.permissions);
    final totalCount =
        context.select<TaskProvider, int>((t) => t.tasks.length);
    final isLoading =
        context.select<TaskProvider, bool>((t) => t.isLoading);
    final statusFilter =
        context.select<TaskProvider, String>((t) => t.statusFilter);
    final searchQuery =
        context.select<TaskProvider, String>((t) => t.searchQuery);
    final tasks = context.select<TaskProvider, List<InspectionTask>>(
      (t) => t.filteredTasks,
    );

    final showEmptyOrLoading = tasks.isEmpty;
    final resultsKey = ValueKey(
      '$statusFilter|$searchQuery|$isLoading|${tasks.isEmpty}',
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Task Manager',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '$totalCount inspection tasks',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (permissions.canCreateTasks)
                      PressScale(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              AppMotion.slideRoute(
                                const CreateTaskWizardScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.indigoAccent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 42),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Task'),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (q) =>
                      context.read<TaskProvider>().setSearchQueryDebounced(q),
                  decoration: InputDecoration(
                    hintText: 'Search tasks, IIR, serial...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppTheme.isDark(context)
                        ? AppTheme.darkCardBg.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.92),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(
                        color: AppTheme.borderColor(context),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(
                        color: AppTheme.borderColor(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', ...AppConfig.taskStatuses].map((status) {
                      final selected = statusFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: PressScale(
                          scale: 0.96,
                          child: AnimatedContainer(
                            duration: AppMotion.resolve(context, AppMotion.fast),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.indigoAccent
                                  : AppTheme.isDark(context)
                                      ? AppTheme.darkCardBg.withValues(
                                          alpha: 0.9,
                                        )
                                      : Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.indigoAccent
                                    : AppTheme.borderColor(context),
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context
                                  .read<TaskProvider>()
                                  .setStatusFilter(status),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.primaryText(context),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<TaskProvider>().loadTasks(),
              child: AnimatedSwitcher(
                duration: AppMotion.resolve(context, AppMotion.fast),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: showEmptyOrLoading
                    ? ListView(
                        key: resultsKey,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        children: [
                          if (isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(28),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.assignment_turned_in_outlined,
                                      size: 40,
                                      color: AppTheme.textMuted,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'No inspection tasks match your filter.',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      )
                    : ListView.builder(
                        key: resultsKey,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return FadeSlideIn(
                            delay: Duration(
                              milliseconds: math.min(index * 30, 150),
                            ),
                            child: TaskCard(
                              key: ValueKey(task.id),
                              task: task,
                              permissions: permissions,
                              onOpenIir: () {
                                Navigator.of(context).push(
                                  AppMotion.slideRoute(IirScreen(task: task)),
                                );
                              },
                              onStatusChanged: (status) async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  await context
                                      .read<TaskProvider>()
                                      .updateTaskStatus(task.id, status);
                                } catch (e) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              },
                              onDelete: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  await context
                                      .read<TaskProvider>()
                                      .deleteTask(task.id);
                                } catch (e) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

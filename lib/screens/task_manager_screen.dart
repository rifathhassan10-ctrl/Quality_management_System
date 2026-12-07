import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../widgets/task_card.dart';
import 'create_task_wizard_screen.dart';
import 'iir_screen.dart';

class TaskManagerScreen extends StatelessWidget {
  const TaskManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final permissions = context.watch<AuthProvider>().permissions;
    final tasks = taskProvider.filteredTasks;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      floatingActionButton: permissions.canCreateTasks
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.indigoAccent,
              foregroundColor: Colors.white,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CreateTaskWizardScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('New Task'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: taskProvider.loadTasks,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Task Manager',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  '${taskProvider.tasks.length} inspection tasks',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: taskProvider.setSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Search tasks',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', ...AppConfig.taskStatuses].map((status) {
                  final selected = taskProvider.statusFilter == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(status),
                      selected: selected,
                      onSelected: (_) => taskProvider.setStatusFilter(status),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (taskProvider.isLoading && tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (tasks.isEmpty)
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
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final task in tasks)
                TaskCard(
                  task: task,
                  permissions: permissions,
                  onOpenIir: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => IirScreen(task: task),
                      ),
                    );
                  },
                  onStatusChanged: (status) =>
                      taskProvider.updateTaskStatus(task.id, status),
                  onDelete: () => taskProvider.deleteTask(task.id),
                ),
          ],
        ),
      ),
    );
  }
}

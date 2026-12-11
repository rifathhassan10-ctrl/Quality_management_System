import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../models/task.dart';
import 'motion_widgets.dart';
import 'status_badge.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.permissions,
    required this.onOpenIir,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final InspectionTask task;
  final RolePermissions permissions;
  final VoidCallback onOpenIir;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final progressValue = task.progressTotal > 0
        ? (task.progressCompleted / task.progressTotal).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: task.category,
                  backgroundColor: const Color(0xFFEEF2FF),
                  foregroundColor: AppTheme.indigoDark,
                ),
                StatusBadge.priority(task.priority),
                Hero(
                  tag: 'task-status-${task.id}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: StatusBadge.taskStatus(task.status),
                  ),
                ),
                if (task.subCategory.isNotEmpty)
                  StatusBadge(
                    label: task.subCategory,
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: AppTheme.textSecondary,
                  ),
                if (task.reference.isNotEmpty)
                  StatusBadge(
                    label: task.reference,
                    backgroundColor: const Color(0xFFECFEFF),
                    foregroundColor: AppTheme.tealDark,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'task-title-${task.id}',
                        child: Material(
                          type: MaterialType.transparency,
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryText(context),
                            ),
                          ),
                        ),
                      ),
                      if (task.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.subtitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.secondaryText(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Options for ${task.taskCode}',
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    } else {
                      onStatusChanged(value);
                    }
                  },
                  itemBuilder: (context) => [
                    for (final status in permissions.allowedStatuses)
                      if (status != task.status)
                        PopupMenuItem(
                          value: status,
                          child: Text('Mark as $status'),
                        ),
                    if (permissions.canDeleteTasks && task.status == 'To Do')
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete Task',
                          style: TextStyle(color: AppTheme.redDanger),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progressValue),
                      duration: AppMotion.resolve(context, AppMotion.normal),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFE2E8F0),
                        color: task.status == 'Complete'
                            ? AppTheme.greenSuccess
                            : AppTheme.indigoAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${task.progressCompleted}/${task.progressTotal}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppTheme.navyPrimary,
                  foregroundColor: Colors.white,
                  child: Text(
                    (task.assignedToName ?? 'U').isNotEmpty
                        ? (task.assignedToName ?? 'U')[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.assignedToName ?? 'Unassigned',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        task.taskCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: PressScale(
                    child: ElevatedButton.icon(
                      onPressed: onOpenIir,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text(
                        'Complete IIR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

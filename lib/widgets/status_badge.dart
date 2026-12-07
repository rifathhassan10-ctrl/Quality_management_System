import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final IconData? icon;

  factory StatusBadge.priority(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return StatusBadge(
          label: priority,
          backgroundColor: const Color(0xFFFEE2E2),
          foregroundColor: AppTheme.redDanger,
        );
      case 'high':
        return StatusBadge(
          label: priority,
          backgroundColor: const Color(0xFFFFEDD5),
          foregroundColor: const Color(0xFFC2410C),
        );
      case 'medium':
        return StatusBadge(
          label: priority,
          backgroundColor: const Color(0xFFFEF3C7),
          foregroundColor: const Color(0xFFB45309),
        );
      default:
        return StatusBadge(
          label: priority,
          backgroundColor: const Color(0xFFF1F5F9),
          foregroundColor: AppTheme.textSecondary,
        );
    }
  }

  factory StatusBadge.taskStatus(String status) {
    switch (status.toLowerCase()) {
      case 'complete':
        return StatusBadge(
          label: status,
          backgroundColor: const Color(0xFFDCFCE7),
          foregroundColor: AppTheme.greenSuccess,
        );
      case 'review':
        return StatusBadge(
          label: status,
          backgroundColor: const Color(0xFFE0E7FF),
          foregroundColor: AppTheme.indigoDark,
        );
      case 'in progress':
        return StatusBadge(
          label: status,
          backgroundColor: const Color(0xFFE0F2FE),
          foregroundColor: const Color(0xFF0369A1),
        );
      default:
        return StatusBadge(
          label: status,
          backgroundColor: const Color(0xFFF1F5F9),
          foregroundColor: AppTheme.textSecondary,
        );
    }
  }

  factory StatusBadge.role(String role) {
    switch (role.toLowerCase()) {
      case 'administration':
        return StatusBadge(
          label: role,
          backgroundColor: const Color(0xFFE0E7FF),
          foregroundColor: AppTheme.indigoDark,
        );
      case 'qc manager':
        return StatusBadge(
          label: role,
          backgroundColor: const Color(0xFFFEF3C7),
          foregroundColor: const Color(0xFFB45309),
        );
      case 'qc engineer':
        return StatusBadge(
          label: role,
          backgroundColor: const Color(0xFFDCFCE7),
          foregroundColor: AppTheme.greenSuccess,
        );
      default:
        return StatusBadge(
          label: role,
          backgroundColor: const Color(0xFFE0F2FE),
          foregroundColor: const Color(0xFF0369A1),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

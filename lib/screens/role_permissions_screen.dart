import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../widgets/status_badge.dart';

/// RBAC Matrix matching `/users/roles` on Qualiflow QMS.
class RolePermissionsScreen extends StatelessWidget {
  const RolePermissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Home > Permissions & Accounts > Role Permissions',
          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
        const SizedBox(height: 6),
        Text(
          'Role Permissions (RBAC Matrix)',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 14),
        for (final role in QmsRole.values)
          _RoleCard(permissions: RolePermissions.forRole(role)),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.permissions});
  final RolePermissions permissions;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusBadge.role(permissions.role.label),
            const SizedBox(height: 12),
            _RowItem('Task Manager', permissions.taskManagerSummary),
            const SizedBox(height: 8),
            _RowItem('User Management', permissions.userManagementSummary),
            const SizedBox(height: 8),
            _RowItem('Login Methods', permissions.loginMethodsSummary),
          ],
        ),
      ),
    );
  }
}

class _RowItem extends StatelessWidget {
  const _RowItem(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

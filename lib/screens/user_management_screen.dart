import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../models/user.dart';
import '../state/auth_provider.dart';
import '../state/user_provider.dart';
import '../widgets/status_badge.dart';
import '../widgets/user_form_dialog.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final auth = context.watch<AuthProvider>();
    final currentUserId = auth.currentUser?.id;
    final canManage = auth.permissions.canManageUsers;
    final users = userProvider.filteredUsers;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.amberAccent,
              foregroundColor: Colors.black,
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => const UserFormDialog(),
                );
              },
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add User'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: userProvider.loadUsers,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            const Text(
              'Home > Permissions & Accounts > User Management',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 6),
            Text(
              'User Management',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: userProvider.setSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Search User',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: userProvider.roleFilter,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Filter by role'),
              items: [
                'All Roles',
                ...QmsRole.values.map((r) => r.label),
              ]
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) {
                if (v != null) userProvider.setRoleFilter(v);
              },
            ),
            const SizedBox(height: 14),
            if (userProvider.isLoading && users.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final user in users)
                _UserCard(
                  user: user,
                  isYou: user.id == currentUserId,
                  canManage: canManage,
                  onEdit: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => UserFormDialog(existingUser: user),
                    );
                  },
                  onRoleChange: (role) =>
                      userProvider.modifyRole(user.id, role),
                  onRemove: () => _confirmRemove(context, userProvider, user),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    UserProvider provider,
    AppUser user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove User'),
        content: Text('Are you sure you want to remove ${user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.redDanger,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove User'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.removeUser(user.id);
    }
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.isYou,
    required this.canManage,
    required this.onEdit,
    required this.onRoleChange,
    required this.onRemove,
  });

  final AppUser user;
  final bool isYou;
  final bool canManage;
  final VoidCallback onEdit;
  final ValueChanged<QmsRole> onRoleChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final locked = user.isPrimaryAdmin;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.navyPrimary,
                  foregroundColor: Colors.white,
                  child: Text(
                    user.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          if (isYou)
                            const StatusBadge(
                              label: 'You',
                              backgroundColor: Color(0xFFE0E7FF),
                              foregroundColor: AppTheme.indigoDark,
                            ),
                          if (!user.hasLoggedIn)
                            const StatusBadge(
                              label: 'Not Logged in',
                              backgroundColor: Color(0xFFF1F5F9),
                              foregroundColor: AppTheme.textMuted,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.role(user.role.label),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${user.designation}${user.dateOfJoining != null ? ' · Joined ${user.dateOfJoining}' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                if (canManage && !locked)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PopupMenuButton<QmsRole>(
                        tooltip: 'Modify Roles',
                        onSelected: onRoleChange,
                        itemBuilder: (_) => QmsRole.values
                            .map(
                              (r) => PopupMenuItem(
                                value: r,
                                child: Text(r.label),
                              ),
                            )
                            .toList(),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.manage_accounts_outlined,
                            size: 20,
                            color: AppTheme.indigoAccent,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit User',
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Remove User',
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: AppTheme.redDanger,
                        ),
                      ),
                    ],
                  )
                else if (locked)
                  const Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: AppTheme.textMuted,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../state/user_provider.dart';
import '../widgets/password_settings_dialog.dart';
import '../widgets/qualiflow_logo.dart';
import 'my_account_screen.dart';
import 'role_permissions_screen.dart';
import 'task_manager_screen.dart';
import 'user_management_screen.dart';

enum QmsSection {
  taskManager,
  userManagement,
  rolePermissions,
  myAccount,
}

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late QmsSection _activeSection;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _activeSection = auth.permissions.canViewUsers
        ? QmsSection.userManagement
        : QmsSection.taskManager;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    final auth = context.read<AuthProvider>();
    final tasks = context.read<TaskProvider>();
    final users = context.read<UserProvider>();
    await Future.wait([
      auth.checkHealth(),
      tasks.loadTasks(),
      if (auth.permissions.canViewUsers) users.loadUsers(),
    ]);
  }

  void _selectSection(QmsSection section) {
    final perms = context.read<AuthProvider>().permissions;
    if ((section == QmsSection.userManagement ||
            section == QmsSection.rolePermissions) &&
        !perms.canViewUsers) {
      return;
    }
    setState(() => _activeSection = section);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskCount = context.watch<TaskProvider>().tasks.length;
    final userCount = context.watch<UserProvider>().users.length;
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();
    final perms = auth.permissions;

    final navItems = <_NavDest>[
      _NavDest(
        section: QmsSection.taskManager,
        label: 'Task Manager',
        shortLabel: 'Tasks',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment,
        badgeCount: taskCount,
      ),
      if (perms.canViewUsers) ...[
        _NavDest(
          section: QmsSection.userManagement,
          label: 'User Management',
          shortLabel: 'Users',
          icon: Icons.people_outline,
          selectedIcon: Icons.people,
          badgeCount: userCount,
        ),
        const _NavDest(
          section: QmsSection.rolePermissions,
          label: 'Role Permissions',
          shortLabel: 'Roles',
          icon: Icons.admin_panel_settings_outlined,
          selectedIcon: Icons.admin_panel_settings,
        ),
      ],
      const _NavDest(
        section: QmsSection.myAccount,
        label: 'My Account',
        shortLabel: 'Account',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ];

    final currentIndex = navItems
        .indexWhere((d) => d.section == _activeSection)
        .clamp(0, navItems.length - 1);

    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: () => _selectSection(
            perms.canViewUsers
                ? QmsSection.userManagement
                : QmsSection.taskManager,
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: QualiflowLogo(showDot: true, fontSize: 19),
          ),
        ),
        actions: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: auth.dbConnected
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: auth.dbConnected
                        ? AppTheme.greenSuccess
                        : AppTheme.amberAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    auth.dbConnected ? 'DB: connected' : 'Offline',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: auth.dbConnected
                          ? AppTheme.greenSuccess
                          : const Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh, size: 21),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => auth.logout(),
            icon: const Icon(Icons.logout, size: 20, color: AppTheme.indigoAccent),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppTheme.cardBg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Qualiflow QMS',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.role.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.indigoAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 10, 16, 6),
                child: Text(
                  'QMS SECTIONS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: [
                    _DrawerTile(
                      icon: Icons.assignment_outlined,
                      label: 'Task Manager',
                      badge: '$taskCount',
                      selected: _activeSection == QmsSection.taskManager,
                      onTap: () {
                        Navigator.pop(context);
                        _selectSection(QmsSection.taskManager);
                      },
                    ),
                    if (perms.canViewUsers) ...[
                      const SizedBox(height: 4),
                      _DrawerTile(
                        icon: Icons.people_outline,
                        label: 'User Management',
                        badge: '$userCount',
                        selected: _activeSection == QmsSection.userManagement,
                        onTap: () {
                          Navigator.pop(context);
                          _selectSection(QmsSection.userManagement);
                        },
                      ),
                      const SizedBox(height: 4),
                      _DrawerTile(
                        icon: Icons.admin_panel_settings_outlined,
                        label: 'Role Permissions',
                        selected: _activeSection == QmsSection.rolePermissions,
                        onTap: () {
                          Navigator.pop(context);
                          _selectSection(QmsSection.rolePermissions);
                        },
                      ),
                    ],
                    const SizedBox(height: 4),
                    _DrawerTile(
                      icon: Icons.person_outline,
                      label: 'My Account',
                      selected: _activeSection == QmsSection.myAccount,
                      onTap: () {
                        Navigator.pop(context);
                        _selectSection(QmsSection.myAccount);
                      },
                    ),
                    const SizedBox(height: 4),
                    _DrawerTile(
                      icon: Icons.lock_outline,
                      label: 'Password Settings',
                      selected: false,
                      onTap: () {
                        Navigator.pop(context);
                        showDialog<void>(
                          context: context,
                          builder: (_) => const PasswordSettingsDialog(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.indigoAccent,
                      foregroundColor: Colors.white,
                      radius: 19,
                      child: Text(
                        user.initials,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            user.role.label,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Logout',
                      onPressed: () {
                        Navigator.pop(context);
                        auth.logout();
                      },
                      icon: const Icon(Icons.logout, size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: currentIndex,
                  backgroundColor: AppTheme.cardBg,
                  labelType: NavigationRailLabelType.all,
                  indicatorColor:
                      AppTheme.indigoAccent.withValues(alpha: 0.14),
                  onDestinationSelected: (idx) =>
                      _selectSection(navItems[idx].section),
                  destinations: navItems
                      .map(
                        (item) => NavigationRailDestination(
                          icon: item.badgeCount != null
                              ? Badge(
                                  label: Text('${item.badgeCount}'),
                                  child: Icon(item.icon),
                                )
                              : Icon(item.icon),
                          selectedIcon: Icon(
                            item.selectedIcon,
                            color: AppTheme.indigoAccent,
                          ),
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _buildBody(user.role, perms)),
              ],
            )
          : _buildBody(user.role, perms),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: currentIndex,
              backgroundColor: AppTheme.cardBg,
              indicatorColor: AppTheme.indigoAccent.withValues(alpha: 0.14),
              onDestinationSelected: (idx) =>
                  _selectSection(navItems[idx].section),
              destinations: navItems
                  .map(
                    (item) => NavigationDestination(
                      icon: item.badgeCount != null
                          ? Badge(
                              label: Text('${item.badgeCount}'),
                              child: Icon(item.icon),
                            )
                          : Icon(item.icon),
                      selectedIcon: Icon(
                        item.selectedIcon,
                        color: AppTheme.indigoAccent,
                      ),
                      label: item.shortLabel,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildBody(QmsRole role, RolePermissions perms) {
    switch (_activeSection) {
      case QmsSection.taskManager:
        return const TaskManagerScreen();
      case QmsSection.userManagement:
        if (!perms.canViewUsers) return const TaskManagerScreen();
        return const UserManagementScreen();
      case QmsSection.rolePermissions:
        if (!perms.canViewUsers) return const TaskManagerScreen();
        return const RolePermissionsScreen();
      case QmsSection.myAccount:
        return const MyAccountScreen();
    }
  }
}

class _NavDest {
  const _NavDest({
    required this.section,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount,
  });

  final QmsSection section;
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
  final int? badgeCount;
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: AppTheme.indigoAccent.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      leading: Icon(
        icon,
        size: 20,
        color: selected ? AppTheme.indigoAccent : AppTheme.textSecondary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppTheme.indigoAccent : AppTheme.textPrimary,
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.indigoAccent
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}

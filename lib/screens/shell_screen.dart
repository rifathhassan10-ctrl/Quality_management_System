import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../models/user.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../state/theme_provider.dart';
import '../state/user_provider.dart';
import '../widgets/animated_app_background.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/password_settings_dialog.dart';
import '../widgets/qms_activity_sheet.dart';
import '../widgets/qualiflow_logo.dart';
import 'announcements_screen.dart';
import 'approvals_screen.dart';
import 'calendar_screen.dart';
import 'complaints_screen.dart';
import 'create_task_wizard_screen.dart';
import 'dashboard_screen.dart';
import 'my_account_screen.dart';
import 'ncr_drn_screen.dart';
import 'register_screen.dart';
import 'role_permissions_screen.dart';
import 'task_manager_screen.dart';
import 'traceability_screen.dart';
import 'user_management_screen.dart';

enum QmsSection {
  dashboard,
  taskManager,
  virRegister,
  iirRegister,
  firRegister,
  dispatchRegister,
  dirRegister,
  ncrRegister,
  drnRegister,
  approvals,
  traceability,
  complaints,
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
    _activeSection = auth.currentUser?.role == QmsRole.administration
        ? QmsSection.userManagement
        : QmsSection.dashboard;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshAll();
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
    if (section == QmsSection.rolePermissions &&
        perms.role != QmsRole.administration) {
      return;
    }
    setState(() => _activeSection = section);
  }

  void _navigateByKey(String key) {
    switch (key) {
      case 'taskManager':
        _selectSection(QmsSection.taskManager);
      case 'iirRegister':
        _selectSection(QmsSection.iirRegister);
      case 'firRegister':
        _selectSection(QmsSection.firRegister);
      case 'virRegister':
        _selectSection(QmsSection.virRegister);
      case 'dispatchRegister':
        _selectSection(QmsSection.dispatchRegister);
      case 'dirRegister':
        _selectSection(QmsSection.dirRegister);
      case 'ncrRegister':
        _selectSection(QmsSection.ncrRegister);
      case 'drnRegister':
        _selectSection(QmsSection.drnRegister);
      case 'approvals':
        _selectSection(QmsSection.approvals);
      case 'traceability':
        _selectSection(QmsSection.traceability);
      case 'complaints':
        _selectSection(QmsSection.complaints);
      default:
        _selectSection(QmsSection.dashboard);
    }
  }

  List<_NavDest> _buildRoleSections(
    RolePermissions perms,
    int taskCount,
    int userCount,
  ) {
    final items = <_NavDest>[
      const _NavDest(
        section: QmsSection.dashboard,
        label: 'Dashboard',
        shortLabel: 'Home',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      _NavDest(
        section: QmsSection.taskManager,
        label: 'Task Manager',
        shortLabel: 'Tasks',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment,
        badgeCount: taskCount,
      ),
    ];

    // Order matches role spec:
    // QC Manager: VIR, IIR, FIR, Dispatch, DIR
    // QC Engineer / QC Inspector: IIR, FIR, DIR
    // QC Engineer Vendor Line: VIR, Dispatch, DIR
    if (perms.role == QmsRole.qcManager ||
        perms.role == QmsRole.administration) {
      items.add(const _NavDest(
        section: QmsSection.virRegister,
        label: 'VIR Register',
        shortLabel: 'VIR',
        icon: Icons.factory_outlined,
        selectedIcon: Icons.factory,
      ));
      items.add(const _NavDest(
        section: QmsSection.iirRegister,
        label: 'IIR Register',
        shortLabel: 'IIR',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2,
      ));
      items.add(const _NavDest(
        section: QmsSection.firRegister,
        label: 'FIR Register',
        shortLabel: 'FIR',
        icon: Icons.verified_outlined,
        selectedIcon: Icons.verified,
      ));
      items.add(const _NavDest(
        section: QmsSection.dispatchRegister,
        label: 'Dispatch Register',
        shortLabel: 'Dispatch',
        icon: Icons.local_shipping_outlined,
        selectedIcon: Icons.local_shipping,
      ));
      items.add(const _NavDest(
        section: QmsSection.dirRegister,
        label: 'DIR',
        shortLabel: 'DIR',
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check,
      ));
    } else {
      if (perms.canViewVirRegister) {
        items.add(const _NavDest(
          section: QmsSection.virRegister,
          label: 'VIR Register',
          shortLabel: 'VIR',
          icon: Icons.factory_outlined,
          selectedIcon: Icons.factory,
        ));
      }
      if (perms.canViewIirRegister) {
        items.add(const _NavDest(
          section: QmsSection.iirRegister,
          label: 'IIR Register',
          shortLabel: 'IIR',
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
        ));
      }
      if (perms.canViewFirRegister) {
        items.add(const _NavDest(
          section: QmsSection.firRegister,
          label: 'FIR Register',
          shortLabel: 'FIR',
          icon: Icons.verified_outlined,
          selectedIcon: Icons.verified,
        ));
      }
      if (perms.canViewDispatchRegister) {
        items.add(const _NavDest(
          section: QmsSection.dispatchRegister,
          label: 'Dispatch Register',
          shortLabel: 'Dispatch',
          icon: Icons.local_shipping_outlined,
          selectedIcon: Icons.local_shipping,
        ));
      }
      if (perms.canViewDir) {
        items.add(const _NavDest(
          section: QmsSection.dirRegister,
          label: 'DIR',
          shortLabel: 'DIR',
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check,
        ));
      }
    }

    items.add(const _NavDest(
      section: QmsSection.ncrRegister,
      label: 'NCR Register',
      shortLabel: 'NCR',
      icon: Icons.report_gmailerrorred_outlined,
      selectedIcon: Icons.report_gmailerrorred,
    ));
    items.add(const _NavDest(
      section: QmsSection.drnRegister,
      label: 'DRN Register',
      shortLabel: 'DRN',
      icon: Icons.assignment_late_outlined,
      selectedIcon: Icons.assignment_late,
    ));

    if (perms.canViewApprovals) {
      items.add(const _NavDest(
        section: QmsSection.approvals,
        label: 'Approvals',
        shortLabel: 'Approvals',
        icon: Icons.approval_outlined,
        selectedIcon: Icons.approval,
      ));
    }
    if (perms.canViewTraceability) {
      items.add(const _NavDest(
        section: QmsSection.traceability,
        label: 'Lot Traceability',
        shortLabel: 'Trace',
        icon: Icons.account_tree_outlined,
        selectedIcon: Icons.account_tree,
      ));
    }
    if (perms.canAccessComplaints) {
      items.add(const _NavDest(
        section: QmsSection.complaints,
        label: 'Field Complaints',
        shortLabel: 'Complaints',
        icon: Icons.support_agent_outlined,
        selectedIcon: Icons.support_agent,
      ));
    }

    if (perms.canViewUsers) {
      items.add(_NavDest(
        section: QmsSection.userManagement,
        label: 'User Management',
        shortLabel: 'Users',
        icon: Icons.people_outline,
        selectedIcon: Icons.people,
        badgeCount: userCount,
      ));
    }
    if (perms.role == QmsRole.administration) {
      items.add(const _NavDest(
        section: QmsSection.rolePermissions,
        label: 'Role Permissions',
        shortLabel: 'Roles',
        icon: Icons.admin_panel_settings_outlined,
        selectedIcon: Icons.admin_panel_settings,
      ));
    }

    items.add(const _NavDest(
      section: QmsSection.myAccount,
      label: 'My Account',
      shortLabel: 'Account',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ));

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, AppUser?>((a) => a.currentUser);
    if (user == null) return const SizedBox.shrink();
    final perms = user.permissions;
    final taskCount = context.select<TaskProvider, int>((t) => t.tasks.length);
    final userCount = context.select<UserProvider, int>((u) => u.users.length);

    final allSections = _buildRoleSections(perms, taskCount, userCount);
    final barItems = allSections.length <= 4
        ? allSections
        : [
            allSections[0],
            allSections[1],
            allSections[2],
            allSections.last,
          ];
    final currentBarIndex =
        barItems.indexWhere((d) => d.section == _activeSection);
    final selectedRailIndex = allSections
        .indexWhere((d) => d.section == _activeSection)
        .clamp(0, allSections.length - 1);

    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final isDark = context.select<ThemeProvider?, bool>(
      (t) => t?.isDark ?? AppTheme.isDark(context),
    );
    final actionBg = isDark
        ? AppTheme.darkCardBg.withValues(alpha: 0.9)
        : Colors.white.withValues(alpha: 0.85);

    return AnimatedAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          shape: const Border(),
          title: GestureDetector(
            onTap: () => _selectSection(
              user.role == QmsRole.administration
                  ? QmsSection.userManagement
                  : QmsSection.dashboard,
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: QualiflowLogo(fontSize: 21),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: PressScale(
                child: IconButton(
                  tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
                  onPressed: () => context.read<ThemeProvider?>()?.toggle(),
                  style: IconButton.styleFrom(
                    backgroundColor: actionBg,
                    shape: const CircleBorder(),
                  ),
                  icon: AnimatedSwitcher(
                    duration: AppMotion.resolve(context, AppMotion.fast),
                    child: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      key: ValueKey(isDark),
                      size: 20,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: PressScale(
                child: IconButton(
                  tooltip: 'Announcements',
                  onPressed: () {
                    Navigator.of(context).push(
                      AppMotion.slideRoute(const AnnouncementsScreen()),
                    );
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: actionBg,
                    shape: const CircleBorder(),
                  ),
                  icon: Badge(
                    smallSize: 8,
                    backgroundColor: AppTheme.redDanger,
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: PressScale(
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _selectSection(QmsSection.myAccount),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: isDark
                        ? AppTheme.indigoAccent.withValues(alpha: 0.25)
                        : const Color(0xFFE0E7FF),
                    foregroundColor: isDark
                        ? const Color(0xFFC7D2FE)
                        : AppTheme.indigoDark,
                    child: Text(
                      user.initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      drawer: Drawer(
        backgroundColor: AppTheme.cardColor(context),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ikin QMS',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryText(context),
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
                    for (final item in allSections) ...[
                      _DrawerTile(
                        icon: item.icon,
                        label: item.label,
                        badge: item.badgeCount != null
                            ? '${item.badgeCount}'
                            : null,
                        selected: _activeSection == item.section,
                        onTap: () {
                          Navigator.pop(context);
                          _selectSection(item.section);
                        },
                      ),
                      const SizedBox(height: 4),
                    ],
                    _DrawerTile(
                      icon: Icons.calendar_month_outlined,
                      label: 'Inspection Schedule',
                      selected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(
                          AppMotion.slideRoute(const CalendarScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    _DrawerTile(
                      icon: Icons.campaign_outlined,
                      label: 'Announcements',
                      selected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AnnouncementsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    _DrawerTile(
                      icon: Icons.history_outlined,
                      label: 'Recent Activity',
                      selected: false,
                      onTap: () {
                        Navigator.pop(context);
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => const QmsActivitySheet(),
                        );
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
                        context.read<AuthProvider>().logout();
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
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: selectedRailIndex,
                          backgroundColor: AppTheme.cardColor(context),
                          labelType: NavigationRailLabelType.all,
                          indicatorColor:
                              AppTheme.indigoAccent.withValues(alpha: 0.14),
                          onDestinationSelected: (idx) =>
                              _selectSection(allSections[idx].section),
                          destinations: allSections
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
                                  label: Text(item.shortLabel),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _buildBody(user.role, perms)),
              ],
            )
          : _buildBody(user.role, perms),
      bottomNavigationBar: isWide
          ? null
          : _FloatingBottomBar(
              items: barItems,
              selectedIndex: currentBarIndex,
              showCreateButton: perms.canCreateTasks,
              onSelect: (idx) => _selectSection(barItems[idx].section),
              onCreateTask: () {
                Navigator.of(context).push(
                  AppMotion.slideRoute(const CreateTaskWizardScreen()),
                );
              },
            ),
    ),
    );
  }

  Widget _buildBody(QmsRole role, RolePermissions perms) {
    switch (_activeSection) {
      case QmsSection.dashboard:
        return DashboardScreen(onNavigateSection: _navigateByKey);
      case QmsSection.taskManager:
        return const TaskManagerScreen();
      case QmsSection.iirRegister:
        return const RegisterScreen(type: RegisterType.iir);
      case QmsSection.firRegister:
        return const RegisterScreen(type: RegisterType.fir);
      case QmsSection.virRegister:
        return const RegisterScreen(type: RegisterType.vir);
      case QmsSection.dispatchRegister:
        return const RegisterScreen(type: RegisterType.dispatch);
      case QmsSection.dirRegister:
        return const RegisterScreen(type: RegisterType.dir);
      case QmsSection.ncrRegister:
        return const NcrDrnScreen(drnOnly: false);
      case QmsSection.drnRegister:
        return const NcrDrnScreen(drnOnly: true);
      case QmsSection.approvals:
        if (!perms.canViewApprovals) {
          return DashboardScreen(onNavigateSection: _navigateByKey);
        }
        return const ApprovalsScreen();
      case QmsSection.traceability:
        if (!perms.canViewTraceability) {
          return DashboardScreen(onNavigateSection: _navigateByKey);
        }
        return const TraceabilityScreen();
      case QmsSection.complaints:
        if (!perms.canAccessComplaints) {
          return DashboardScreen(onNavigateSection: _navigateByKey);
        }
        return const ComplaintsScreen();
      case QmsSection.userManagement:
        if (!perms.canViewUsers) {
          return DashboardScreen(onNavigateSection: _navigateByKey);
        }
        return const UserManagementScreen();
      case QmsSection.rolePermissions:
        if (role != QmsRole.administration) {
          return DashboardScreen(onNavigateSection: _navigateByKey);
        }
        return const RolePermissionsScreen();
      case QmsSection.myAccount:
        return const MyAccountScreen();
    }
  }
}

class _FloatingBottomBar extends StatelessWidget {
  const _FloatingBottomBar({
    required this.items,
    required this.selectedIndex,
    required this.showCreateButton,
    required this.onSelect,
    required this.onCreateTask,
  });

  final List<_NavDest> items;
  final int selectedIndex;
  final bool showCreateButton;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreateTask;

  @override
  Widget build(BuildContext context) {
    final leftItems = items.length >= 2 ? items.sublist(0, 2) : items;
    final rightItems = items.length > 2 ? items.sublist(2) : <_NavDest>[];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.isDark(context)
                ? AppTheme.darkCardBg.withValues(alpha: 0.96)
                : Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.borderColor(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: AppTheme.isDark(context) ? 0.35 : 0.08,
                ),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              for (int i = 0; i < leftItems.length; i++)
                _BarItemButton(
                  item: leftItems[i],
                  selected: selectedIndex == i,
                  onTap: () => onSelect(i),
                ),
              if (showCreateButton)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: PressScale(
                    scale: 0.94,
                    child: Material(
                      color: AppTheme.indigoAccent,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: AppTheme.indigoAccent.withValues(alpha: 0.4),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onCreateTask,
                        child: const SizedBox(
                          width: 46,
                          height: 46,
                          child: Icon(Icons.add, color: Colors.white, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),
              for (int j = 0; j < rightItems.length; j++)
                _BarItemButton(
                  item: rightItems[j],
                  selected: selectedIndex == leftItems.length + j,
                  onTap: () => onSelect(leftItems.length + j),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarItemButton extends StatelessWidget {
  const _BarItemButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavDest item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final animDuration = AppMotion.resolve(context, AppMotion.normal);
    return Expanded(
      child: PressScale(
        scale: 0.96,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? AppTheme.indigoAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.08 : 1.0,
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 20,
                    color: selected
                        ? Colors.white
                        : AppTheme.secondaryText(context),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.shortLabel,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? Colors.white
                          : AppTheme.secondaryText(context),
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
        color: selected
            ? AppTheme.indigoAccent
            : AppTheme.secondaryText(context),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? AppTheme.indigoAccent
              : AppTheme.primaryText(context),
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.indigoAccent
                    : AppTheme.subtleFill(context),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : AppTheme.secondaryText(context),
                ),
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}

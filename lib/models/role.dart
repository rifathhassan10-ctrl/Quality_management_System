/// Exact User Roles and RBAC Authorities from `/users/roles` on Qualiflow QMS.
enum QmsRole {
  administration('Administration'),
  qcManager('QC Manager'),
  qcEngineer('QC Engineer'),
  qcInspector('QC Inspector');

  const QmsRole(this.label);
  final String label;

  static QmsRole fromString(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    for (final role in QmsRole.values) {
      if (role.label.toLowerCase() == normalized) {
        return role;
      }
    }
    return QmsRole.qcInspector;
  }
}

class RolePermissions {
  const RolePermissions({
    required this.role,
    required this.canViewUsers,
    required this.canManageUsers,
    required this.canViewTasks,
    required this.canCreateTasks,
    required this.canUpdateTasks,
    required this.canDeleteTasks,
    required this.allowedStatuses,
    required this.taskManagerSummary,
    required this.userManagementSummary,
    required this.loginMethodsSummary,
  });

  final QmsRole role;
  final bool canViewUsers;
  final bool canManageUsers;
  final bool canViewTasks;
  final bool canCreateTasks;
  final bool canUpdateTasks;
  final bool canDeleteTasks;
  final List<String> allowedStatuses;
  final String taskManagerSummary;
  final String userManagementSummary;
  final String loginMethodsSummary;

  static const List<String> _allStatuses = [
    'To Do',
    'In Progress',
    'Review',
    'Complete',
  ];

  static RolePermissions forRole(QmsRole role) {
    switch (role) {
      case QmsRole.administration:
        return const RolePermissions(
          role: QmsRole.administration,
          canViewUsers: true,
          canManageUsers: true,
          canViewTasks: true,
          canCreateTasks: true,
          canUpdateTasks: true,
          canDeleteTasks: true,
          allowedStatuses: _allStatuses,
          taskManagerSummary:
              'View, Create, Edit & Delete Before Acceptance (Assigner), Advance & Complete IIR',
          userManagementSummary:
              'View, Add User, Edit User, Modify Roles, Remove User',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
      case QmsRole.qcManager:
        return const RolePermissions(
          role: QmsRole.qcManager,
          canViewUsers: false,
          canManageUsers: false,
          canViewTasks: true,
          canCreateTasks: true,
          canUpdateTasks: true,
          canDeleteTasks: true,
          allowedStatuses: _allStatuses,
          taskManagerSummary:
              'View, Create, Edit & Delete Before Acceptance (Assigner), Advance & Complete IIR',
          userManagementSummary: 'No Access',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
      case QmsRole.qcEngineer:
        return const RolePermissions(
          role: QmsRole.qcEngineer,
          canViewUsers: false,
          canManageUsers: false,
          canViewTasks: true,
          canCreateTasks: true,
          canUpdateTasks: true,
          canDeleteTasks: true,
          allowedStatuses: _allStatuses,
          taskManagerSummary:
              'View, Create, Edit & Delete Before Acceptance (Assigner), Advance & Complete IIR',
          userManagementSummary: 'No Access',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
      case QmsRole.qcInspector:
        return const RolePermissions(
          role: QmsRole.qcInspector,
          canViewUsers: false,
          canManageUsers: false,
          canViewTasks: true,
          canCreateTasks: false,
          canUpdateTasks: true,
          canDeleteTasks: false,
          allowedStatuses: ['In Progress', 'Review', 'Complete'],
          taskManagerSummary:
              'View, Accept Assigned Tasks & Complete IIR',
          userManagementSummary: 'No Access',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
    }
  }
}

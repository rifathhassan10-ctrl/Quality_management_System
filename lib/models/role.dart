/// Exact User Roles and RBAC Authorities from Qualiflow QMS (`/api/rbac`).
enum QmsRole {
  administration('Administration'),
  qcManager('QC Manager'),
  qcEngineer('QC Engineer'),
  qcEngineerVendorLine('QC Engineer Vendor Line'),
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
    required this.allowedCreateCategories,
    required this.canViewIirRegister,
    required this.canViewFirRegister,
    required this.canViewVirRegister,
    required this.canViewDispatchRegister,
    required this.canViewDir,
    required this.canWorkNcrs,
    required this.canViewApprovals,
    required this.canApprove,
    required this.canViewTraceability,
    required this.canAccessComplaints,
    required this.canViewRbac,
    required this.canManageRbac,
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
  final List<String> allowedCreateCategories;
  final bool canViewIirRegister;
  final bool canViewFirRegister;
  final bool canViewVirRegister;
  final bool canViewDispatchRegister;
  final bool canViewDir;
  final bool canWorkNcrs;
  final bool canViewApprovals;
  final bool canApprove;
  final bool canViewTraceability;
  final bool canAccessComplaints;
  final bool canViewRbac;
  final bool canManageRbac;
  final String taskManagerSummary;
  final String userManagementSummary;
  final String loginMethodsSummary;

  static const List<String> _allStatuses = [
    'To Do',
    'In Progress',
    'Review',
    'Complete',
  ];

  static const String catIir = 'Inward Inspection';
  static const String catFir = 'Device Inspection';
  static const String catVir = 'Vendor-line Inspection';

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
          allowedCreateCategories: [catIir, catFir, catVir],
          canViewIirRegister: true,
          canViewFirRegister: true,
          canViewVirRegister: true,
          canViewDispatchRegister: true,
          canViewDir: true,
          canWorkNcrs: true,
          canViewApprovals: true,
          canApprove: true,
          canViewTraceability: true,
          canAccessComplaints: true,
          canViewRbac: true,
          canManageRbac: true,
          taskManagerSummary:
              'View, Create (IIR, VIR, FIR), Edit & Delete Before Acceptance, Advance & Complete IIR',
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
          allowedCreateCategories: [catIir, catFir, catVir],
          canViewIirRegister: true,
          canViewFirRegister: true,
          canViewVirRegister: true,
          canViewDispatchRegister: true,
          canViewDir: true,
          canWorkNcrs: true,
          canViewApprovals: true,
          canApprove: true,
          canViewTraceability: true,
          canAccessComplaints: true,
          canViewRbac: false,
          canManageRbac: false,
          taskManagerSummary:
              'View, Create (IIR, VIR, FIR), Edit & Delete Before Acceptance, Advance & Complete IIR',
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
          allowedCreateCategories: [catIir, catFir],
          canViewIirRegister: true,
          canViewFirRegister: true,
          canViewVirRegister: false,
          canViewDispatchRegister: false,
          canViewDir: true,
          canWorkNcrs: true,
          canViewApprovals: true,
          canApprove: true,
          canViewTraceability: false,
          canAccessComplaints: true,
          canViewRbac: false,
          canManageRbac: false,
          taskManagerSummary:
              'View, Create (IIR & FIR only), Edit & Delete Before Acceptance, Advance & Complete IIR',
          userManagementSummary: 'No Access',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
      case QmsRole.qcEngineerVendorLine:
        return const RolePermissions(
          role: QmsRole.qcEngineerVendorLine,
          canViewUsers: false,
          canManageUsers: false,
          canViewTasks: true,
          canCreateTasks: true,
          canUpdateTasks: true,
          canDeleteTasks: true,
          allowedStatuses: _allStatuses,
          allowedCreateCategories: [catVir],
          canViewIirRegister: false,
          canViewFirRegister: false,
          canViewVirRegister: true,
          canViewDispatchRegister: true,
          canViewDir: true,
          canWorkNcrs: true,
          canViewApprovals: false,
          canApprove: false,
          canViewTraceability: false,
          canAccessComplaints: true,
          canViewRbac: false,
          canManageRbac: false,
          taskManagerSummary:
              'View, Create (VIR only), Edit & Delete Before Acceptance, Advance & Complete IIR',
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
          allowedStatuses: _allStatuses,
          allowedCreateCategories: [],
          canViewIirRegister: true,
          canViewFirRegister: true,
          canViewVirRegister: false,
          canViewDispatchRegister: false,
          canViewDir: true,
          canWorkNcrs: false,
          canViewApprovals: false,
          canApprove: false,
          canViewTraceability: false,
          canAccessComplaints: false,
          canViewRbac: false,
          canManageRbac: false,
          taskManagerSummary: 'View, Accept Assigned Tasks & Complete IIR',
          userManagementSummary: 'No Access',
          loginMethodsSummary: 'Email/Password + Google OAuth',
        );
    }
  }
}

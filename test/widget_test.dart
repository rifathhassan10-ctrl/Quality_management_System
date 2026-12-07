import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quality_management_system/config/app_config.dart';
import 'package:quality_management_system/config/app_theme.dart';
import 'package:quality_management_system/config/validators.dart';
import 'package:quality_management_system/models/role.dart';
import 'package:quality_management_system/screens/create_task_wizard_screen.dart';
import 'package:quality_management_system/screens/iir_screen.dart';
import 'package:quality_management_system/screens/login_screen.dart';
import 'package:quality_management_system/screens/my_account_screen.dart';
import 'package:quality_management_system/screens/role_permissions_screen.dart';
import 'package:quality_management_system/screens/shell_screen.dart';
import 'package:quality_management_system/screens/task_manager_screen.dart';
import 'package:quality_management_system/screens/user_management_screen.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';
import 'package:quality_management_system/services/mock_seed_service.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';
import 'package:quality_management_system/state/auth_provider.dart';
import 'package:quality_management_system/state/task_provider.dart';
import 'package:quality_management_system/state/user_provider.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('Qualiflow QMS core validation & RBAC', () {
    test('seeded admin account authenticates with Administration role', () {
      final user = MockSeedService.instance.authenticate(
        AppConfig.seededAdminEmail,
        AppConfig.seededAdminPassword,
      );
      expect(user, isNotNull);
      expect(user!.role, QmsRole.administration);
      expect(user.permissions.canViewUsers, isTrue);
      expect(user.permissions.canManageUsers, isTrue);
      expect(user.permissions.canCreateTasks, isTrue);
      expect(user.permissions.canDeleteTasks, isTrue);
    });

    test('QC Inspector permissions match web RBAC matrix', () {
      final perms = RolePermissions.forRole(QmsRole.qcInspector);
      expect(perms.canViewUsers, isFalse);
      expect(perms.canManageUsers, isFalse);
      expect(perms.canViewTasks, isTrue);
      expect(perms.canCreateTasks, isFalse);
      expect(perms.canUpdateTasks, isTrue);
      expect(perms.canDeleteTasks, isFalse);
    });

    test('device identifier validator accepts valid serials and rejects invalid',
        () {
      expect(FormValidators.deviceIdentifier('QF400X-2612-0084'), isNull);
      expect(FormValidators.deviceIdentifier('SN/2026/001'), isNull);
      expect(FormValidators.deviceIdentifier(''), isNotNull);
      expect(FormValidators.deviceIdentifier('AB'), isNotNull);
    });
  });

  group('Responsive UI — zero overflow on 320px narrow mobile screen', () {
    Future<void> pumpAtNarrowSize(
      WidgetTester tester,
      Widget child, {
      bool loggedIn = true,
    }) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = ApiClient(
        client: MockClient((_) async => throw const SocketException('Offline')),
      );
      final auth = AuthProvider(api, AuthService(api));
      if (loggedIn) {
        await auth.loginWithEmail(
          AppConfig.seededAdminEmail,
          AppConfig.seededAdminPassword,
        );
      }
      final tasks = TaskProvider(TaskService(api));
      final users = UserProvider(UserService(api));
      await tasks.loadTasks();
      await users.loadUsers();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: users),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.15),
              ),
              child: child,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('LoginScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const LoginScreen(), loggedIn: false);
      expect(find.text('Log in to Qualiflow'), findsOneWidget);
      expect(find.text('Log in with Google'), findsOneWidget);
    });

    testWidgets('ShellScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const ShellScreen());
      expect(find.byType(ShellScreen), findsOneWidget);
    });

    testWidgets('TaskManagerScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const TaskManagerScreen());
      expect(find.text('Task Manager'), findsOneWidget);
    });

    testWidgets('UserManagementScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const UserManagementScreen());
      expect(find.text('User Management'), findsOneWidget);
    });

    testWidgets('RolePermissionsScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const RolePermissionsScreen());
      expect(find.text('Role Permissions (RBAC Matrix)'), findsOneWidget);
    });

    testWidgets('MyAccountScreen renders without overflow', (tester) async {
      await pumpAtNarrowSize(tester, const MyAccountScreen());
      expect(find.text('My Account'), findsOneWidget);
    });

    testWidgets('IirScreen renders without overflow', (tester) async {
      final deviceTask = MockSeedService.instance.tasks.firstWhere(
        (t) => t.isDeviceInspection,
      );
      await pumpAtNarrowSize(tester, IirScreen(task: deviceTask));
      await tester.scrollUntilVisible(
        find.text('Parameters'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Parameters'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Lot Disposition & Sign-Off'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lot Disposition & Sign-Off'), findsOneWidget);
    });

    testWidgets('CreateTaskWizardScreen renders without overflow',
        (tester) async {
      await pumpAtNarrowSize(tester, const CreateTaskWizardScreen());
      expect(find.text('Create Inspection Task'), findsOneWidget);
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quality_management_system/config/app_theme.dart';
import 'package:quality_management_system/core/network/connectivity_service.dart';
import 'package:quality_management_system/core/storage/local_storage_service.dart';
import 'package:quality_management_system/models/role.dart';
import 'package:quality_management_system/repositories/task_repository.dart';
import 'package:quality_management_system/repositories/user_repository.dart';
import 'package:quality_management_system/screens/create_task_wizard_screen.dart';
import 'package:quality_management_system/screens/dashboard_screen.dart';
import 'package:quality_management_system/screens/shell_screen.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';
import 'package:quality_management_system/services/qms_records_service.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';
import 'package:quality_management_system/state/auth_provider.dart';
import 'package:quality_management_system/state/qms_records_provider.dart';
import 'package:quality_management_system/state/task_provider.dart';
import 'package:quality_management_system/state/user_provider.dart';

class _MemSecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Role permissions & category restrictions', () {
    test('parses all 5 backend role strings accurately', () {
      expect(QmsRole.fromString('QC Inspector'), QmsRole.qcInspector);
      expect(QmsRole.fromString('QC Engineer'), QmsRole.qcEngineer);
      expect(
        QmsRole.fromString('QC Engineer Vendor Line'),
        QmsRole.qcEngineerVendorLine,
      );
      expect(QmsRole.fromString('QC Manager'), QmsRole.qcManager);
      expect(QmsRole.fromString('Administration'), QmsRole.administration);
    });

    test('enforces exact registers and task creation categories per role', () {
      final inspector = RolePermissions.forRole(QmsRole.qcInspector);
      expect(inspector.canCreateTasks, isFalse);
      expect(inspector.canViewIirRegister, isTrue);
      expect(inspector.canViewFirRegister, isTrue);
      expect(inspector.canViewVirRegister, isFalse);
      expect(inspector.canViewDispatchRegister, isFalse);
      expect(inspector.canViewDir, isTrue);
      expect(inspector.canWorkNcrs, isFalse);
      expect(inspector.canViewApprovals, isFalse);
      expect(inspector.canViewTraceability, isFalse);
      expect(inspector.canAccessComplaints, isFalse);

      final engineer = RolePermissions.forRole(QmsRole.qcEngineer);
      expect(engineer.canCreateTasks, isTrue);
      expect(
        engineer.allowedCreateCategories,
        [RolePermissions.catIir, RolePermissions.catFir],
      );
      expect(engineer.canViewIirRegister, isTrue);
      expect(engineer.canViewFirRegister, isTrue);
      expect(engineer.canViewVirRegister, isFalse);
      expect(engineer.canViewDispatchRegister, isFalse);
      expect(engineer.canViewDir, isTrue);
      expect(engineer.canWorkNcrs, isTrue);
      expect(engineer.canViewApprovals, isTrue);
      expect(engineer.canViewTraceability, isFalse);
      expect(engineer.canAccessComplaints, isTrue);

      final vendor = RolePermissions.forRole(QmsRole.qcEngineerVendorLine);
      expect(vendor.canCreateTasks, isTrue);
      expect(vendor.allowedCreateCategories, [RolePermissions.catVir]);
      expect(vendor.canViewVirRegister, isTrue);
      expect(vendor.canViewDispatchRegister, isTrue);
      expect(vendor.canViewDir, isTrue);
      expect(vendor.canViewIirRegister, isFalse);
      expect(vendor.canViewFirRegister, isFalse);
      expect(vendor.canWorkNcrs, isTrue);
      expect(vendor.canViewApprovals, isFalse);
      expect(vendor.canAccessComplaints, isTrue);

      final manager = RolePermissions.forRole(QmsRole.qcManager);
      expect(manager.canViewUsers, isFalse);
      expect(manager.canManageUsers, isFalse);
      expect(manager.canCreateTasks, isTrue);
      expect(manager.canViewApprovals, isTrue);
      expect(manager.canViewTraceability, isTrue);
      expect(manager.canAccessComplaints, isTrue);
      expect(manager.canViewRbac, isFalse);

      final admin = RolePermissions.forRole(QmsRole.administration);
      expect(admin.canViewUsers, isTrue);
      expect(admin.canViewRbac, isTrue);
      expect(admin.canManageRbac, isTrue);
      expect(admin.canViewTraceability, isTrue);
      expect(
        manager.allowedCreateCategories,
        [
          RolePermissions.catIir,
          RolePermissions.catFir,
          RolePermissions.catVir,
        ],
      );
      expect(manager.canViewVirRegister, isTrue);
      expect(manager.canViewIirRegister, isTrue);
      expect(manager.canViewFirRegister, isTrue);
      expect(manager.canViewDispatchRegister, isTrue);
      expect(manager.canViewDir, isTrue);
    });
  });

  group('Widget verification for each test role', () {
    Future<void> pumpRoleWidget(
      WidgetTester tester, {
      required String email,
      required String roleLabel,
      required Widget child,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemSecureStore());
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'token': 'jwt-$email',
                  'user': {
                    '_id': 'u-$email',
                    'name': roleLabel,
                    'email': email,
                    'role': roleLabel,
                    'designation': 'TEST',
                  },
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/health')) {
            return http.Response(
              jsonEncode({'status': 'ok', 'database': 'connected'}),
              200,
            );
          }
          if (request.url.path.endsWith('/tasks') ||
              request.url.path.endsWith('/users')) {
            return http.Response(jsonEncode({'data': []}), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final ctrl = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(ctrl.close);
      final connectivity = ConnectivityService(
        healthCheck: () async => true,
        connectivityStream: ctrl.stream,
        observeLifecycle: false,
      );
      addTearDown(connectivity.dispose);
      await connectivity.initialize();

      final auth = AuthProvider(api, AuthService(api), storage: storage);
      await auth.loginWithEmail(email, '123456');

      final tasks = TaskProvider(
        TaskRepository(
          taskService: TaskService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      final users = UserProvider(
        UserRepository(
          userService: UserService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );

      final qmsRecords = QmsRecordsProvider(
        QmsRecordsService(api),
        connectivity,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: storage),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: users),
            ChangeNotifierProvider.value(value: qmsRecords),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: child,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('QC Engineer wizard allows only IIR and FIR', (tester) async {
      await pumpRoleWidget(
        tester,
        email: 'qcengineertest@gmail.com',
        roleLabel: 'QC Engineer',
        child: const CreateTaskWizardScreen(),
      );
      expect(find.text('Inward Inspection (IIR)'), findsOneWidget);
      expect(find.text('Device Inspection (FIR)'), findsOneWidget);
      expect(find.text('Vendor - line QC (VIR)'), findsNothing);
    });

    testWidgets('QC Engineer Vendor Line wizard allows only VIR',
        (tester) async {
      await pumpRoleWidget(
        tester,
        email: 'qcvendortest@gmail.com',
        roleLabel: 'QC Engineer Vendor Line',
        child: const CreateTaskWizardScreen(),
      );
      expect(find.text('Vendor - line QC (VIR)'), findsOneWidget);
      expect(find.text('Inward Inspection (IIR)'), findsNothing);
      expect(find.text('Device Inspection (FIR)'), findsNothing);
    });

    testWidgets('QC Manager Shell shows all 7 modules in Dashboard',
        (tester) async {
      await pumpRoleWidget(
        tester,
        email: 'qcmanagertest@gmail.com',
        roleLabel: 'QC Manager',
        child: const ShellScreen(),
      );
      final dashFinder = find.byType(DashboardScreen);
      Finder inDash(String text) =>
          find.descendant(of: dashFinder, matching: find.text(text));

      for (final label in [
        'Task Manager',
        'IIR Register',
        'FIR Register',
        'VIR Register',
        'Dispatch Register',
        'DIR',
        'NCR Register',
        'DRN Register',
        'Approvals',
        'Lot Traceability',
        'Field Complaints',
      ]) {
        for (var i = 0; i < 6 && inDash(label).evaluate().isEmpty; i++) {
          await tester.drag(dashFinder, const Offset(0, -250));
          await tester.pump();
        }
        expect(inDash(label), findsOneWidget);
      }
    });
  });
}

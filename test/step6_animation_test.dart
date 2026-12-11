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
import 'package:quality_management_system/models/task.dart';
import 'package:quality_management_system/repositories/task_repository.dart';
import 'package:quality_management_system/repositories/user_repository.dart';
import 'package:quality_management_system/screens/announcements_screen.dart';
import 'package:quality_management_system/screens/approvals_screen.dart';
import 'package:quality_management_system/screens/calendar_screen.dart';
import 'package:quality_management_system/screens/create_task_wizard_screen.dart';
import 'package:quality_management_system/screens/dashboard_screen.dart';
import 'package:quality_management_system/screens/iir_screen.dart';
import 'package:quality_management_system/screens/my_account_screen.dart';
import 'package:quality_management_system/screens/ncr_drn_screen.dart';
import 'package:quality_management_system/screens/shell_screen.dart';
import 'package:quality_management_system/screens/task_manager_screen.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';
import 'package:quality_management_system/services/qms_records_service.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';
import 'package:quality_management_system/state/auth_provider.dart';
import 'package:quality_management_system/state/qms_records_provider.dart';
import 'package:quality_management_system/state/task_provider.dart';
import 'package:quality_management_system/state/theme_provider.dart';
import 'package:quality_management_system/state/user_provider.dart';
import 'package:quality_management_system/widgets/animated_app_background.dart';
import 'package:quality_management_system/widgets/motion_widgets.dart';
import 'package:quality_management_system/widgets/qms_charts.dart';

class _MemSecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

Future<Widget> _buildTestApp({
  required String roleLabel,
  required Widget child,
  bool disableAnimations = true,
  double textScale = 1.15,
}) async {
  SharedPreferences.setMockInitialValues({});
  final mockHttp = MockClient((req) async {
    final p = req.url.path;
    if (p.endsWith('/health')) {
      return http.Response(jsonEncode({'ok': true}), 200);
    }
    if (p.endsWith('/auth/login')) {
      return http.Response(
        jsonEncode({
          'token': 'jwt-test',
          'user': {
            'id': 'u1',
            'name': 'Test $roleLabel',
            'email': 'test@sectorqube.com',
            'role': roleLabel,
          },
        }),
        200,
      );
    }
    if (p.endsWith('/tasks')) {
      return http.Response(
        jsonEncode({
          'tasks': [
            {
              '_id': 't1',
              'taskCode': 'TSK-101',
              'title': 'XL4015 Buck Module Inspection',
              'category': 'Inward Inspection',
              'subCategory': 'Raw Material',
              'priority': 'High',
              'status': 'Review',
              'assignedToName': 'Test $roleLabel',
            },
          ],
        }),
        200,
      );
    }
    if (p.endsWith('/ncr')) {
      return http.Response(
        jsonEncode({
          'ncrs': [
            {
              '_id': 'n1',
              'ncrNumber': 'NCR-2026-01',
              'title': 'Solder bridge defect',
              'status': 'Open',
              'rejectedQty': 3,
              'createdAt': DateTime.now().toIso8601String(),
            },
          ],
        }),
        200,
      );
    }
    if (p.endsWith('/users')) {
      return http.Response(jsonEncode({'users': []}), 200);
    }
    return http.Response(jsonEncode({}), 200);
  });

  final api = ApiClient(client: mockHttp);
  final storage = LocalStorageService(secureStore: _MemSecureStore());
  final authService = AuthService(api);
  final conn = ConnectivityService(
    healthCheck: authService.checkHealth,
    connectivityStream: const Stream<List<ConnectivityResult>>.empty(),
    observeLifecycle: false,
  );
  await conn.initialize();

  final auth = AuthProvider(api, authService, storage: storage);
  await auth.loginWithEmail('test@sectorqube.com', '123456');

  final tasks = TaskProvider(
    TaskRepository(
      taskService: TaskService(api),
      storage: storage,
      connectivity: conn,
    ),
  );
  await tasks.loadTasks();

  final users = UserProvider(
    UserRepository(
      userService: UserService(api),
      storage: storage,
      connectivity: conn,
    ),
  );
  final qms = QmsRecordsProvider(QmsRecordsService(api), conn);
  await qms.loadNcrs();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: conn),
      Provider.value(value: storage),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: tasks),
      ChangeNotifierProvider.value(value: users),
      ChangeNotifierProvider.value(value: qms),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme(),
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: widget!,
      ),
      home: AnimatedAppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: child,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Animation pass & reduced motion', () {
    testWidgets('respects disableAnimations in AppMotion and AnimatedAppBackground',
        (tester) async {
      late Duration resolvedReduced;
      late Duration resolvedNormal;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolvedReduced = AppMotion.resolve(context, AppMotion.normal);
              return const AnimatedAppBackground(child: SizedBox.shrink());
            },
          ),
        ),
      );
      expect(resolvedReduced, Duration.zero);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Builder(
            builder: (context) {
              resolvedNormal = AppMotion.resolve(context, AppMotion.normal);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolvedNormal, AppMotion.normal);
    });

    testWidgets('NCR trend chart crossfades ranges and shows tooltip on tap',
        (tester) async {
      final app = await _buildTestApp(
        roleLabel: 'QC Manager',
        child: const NcrDrnScreen(drnOnly: false),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text('7D'), findsOneWidget);
      expect(find.text('30D'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);

      await tester.tap(find.text('30D'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(QualityTrendChart));
      await tester.pumpAndSettle();
      expect(find.textContaining('Closed:'), findsOneWidget);
    });

    testWidgets('CalendarScreen switches months and toggles View all cleanly',
        (tester) async {
      final app = await _buildTestApp(
        roleLabel: 'QC Manager',
        child: const CalendarScreen(),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      expect(find.text('My Schedule'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('View all'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Upcoming'), findsOneWidget);
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(find.text('Selected day'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ThemeProvider toggles dark mode from ShellScreen top button',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final themeProvider = ThemeProvider();
      await themeProvider.initialize();
      expect(themeProvider.isDark, isFalse);

      final mockHttp = MockClient((req) async {
        final p = req.url.path;
        if (p.endsWith('/health')) {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (p.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'token': 'jwt-test',
              'user': {
                'id': 'u1',
                'name': 'Test Manager',
                'email': 'test@sectorqube.com',
                'role': 'QC Manager',
              },
            }),
            200,
          );
        }
        if (p.endsWith('/tasks')) {
          return http.Response(jsonEncode({'tasks': []}), 200);
        }
        if (p.endsWith('/ncr')) {
          return http.Response(jsonEncode({'ncrs': []}), 200);
        }
        if (p.endsWith('/users')) {
          return http.Response(jsonEncode({'users': []}), 200);
        }
        return http.Response(jsonEncode({}), 200);
      });

      final api = ApiClient(client: mockHttp);
      final storage = LocalStorageService(secureStore: _MemSecureStore());
      final authService = AuthService(api);
      final conn = ConnectivityService(
        healthCheck: authService.checkHealth,
        connectivityStream: const Stream<List<ConnectivityResult>>.empty(),
        observeLifecycle: false,
      );
      await conn.initialize();

      final auth = AuthProvider(api, authService, storage: storage);
      await auth.loginWithEmail('test@sectorqube.com', '123456');
      final tasks = TaskProvider(
        TaskRepository(
          taskService: TaskService(api),
          storage: storage,
          connectivity: conn,
        ),
      );
      final users = UserProvider(
        UserRepository(
          userService: UserService(api),
          storage: storage,
          connectivity: conn,
        ),
      );
      final qms = QmsRecordsProvider(QmsRecordsService(api), conn);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: conn),
            Provider.value(value: storage),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: users),
            ChangeNotifierProvider.value(value: qms),
            ChangeNotifierProvider.value(value: themeProvider),
          ],
          child: Selector<ThemeProvider, ThemeMode>(
            selector: (_, t) => t.themeMode,
            builder: (context, mode, _) => MaterialApp(
              theme: AppTheme.lightTheme(),
              darkTheme: AppTheme.darkTheme(),
              themeMode: mode,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
              home: const ShellScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pumpAndSettle();

      expect(themeProvider.isDark, isTrue);
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('4 roles & 320x640 at 1.15x text scale', () {
    for (final role in [
      'QC Inspector',
      'QC Engineer',
      'QC Engineer Vendor Line',
      'QC Manager',
    ]) {
      testWidgets('$role TaskManagerScreen renders cleanly at 320x640 @ 1.15x',
          (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final app = await _buildTestApp(
          roleLabel: role,
          child: const TaskManagerScreen(),
        );
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        if (role == 'QC Inspector') {
          expect(find.text('Add Task'), findsNothing);
        } else {
          expect(find.text('Add Task'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('All animated screens render without overflow at 320x640 @ 1.15x',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final task = InspectionTask(
        id: 't1',
        taskCode: 'TSK-101',
        title: 'XL4015 Buck Module Inspection',
        category: 'Inward Inspection',
        subCategory: 'Raw Material',
        priority: 'High',
        status: 'Review',
        reference: 'IIR / 26-27 / 001',
      );

      for (final screen in [
        DashboardScreen(onNavigateSection: (_) {}),
        const NcrDrnScreen(drnOnly: false),
        const ApprovalsScreen(),
        const CalendarScreen(),
        const AnnouncementsScreen(),
        const MyAccountScreen(),
        IirScreen(task: task),
        const CreateTaskWizardScreen(),
      ]) {
        final app = await _buildTestApp(
          roleLabel: 'QC Manager',
          child: screen,
        );
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
      }
    });
  });
}

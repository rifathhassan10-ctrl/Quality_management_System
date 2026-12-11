import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
import 'package:quality_management_system/screens/iir_screen.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';
import 'package:quality_management_system/state/auth_provider.dart';
import 'package:quality_management_system/state/task_provider.dart';
import 'package:quality_management_system/state/user_provider.dart';

class _InMemSecureStore implements SecureKeyValueStore {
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

  group('Step 4 — PopScope user-scoped draft persistence', () {
    Future<({
      LocalStorageService storage,
      AuthProvider auth,
      TaskProvider tasks,
      UserProvider users,
    })> createHarness({
      required String email,
      required bool serverUp,
    }) async {
      final storage = LocalStorageService(secureStore: _InMemSecureStore());
      final api = ApiClient(
        client: MockClient((request) async {
          if (!serverUp && !request.url.path.endsWith('/auth/login')) {
            throw const SocketException('Offline');
          }
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'token': 'jwt-$email',
                  'user': {
                    '_id': 'u-$email',
                    'name': email.split('@').first,
                    'email': email,
                    'role': 'Administration',
                    'designation': 'Admin',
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
          if (request.method == 'PUT' && request.url.path.endsWith('/iir')) {
            return http.Response(
              jsonEncode({
                'data': {
                  '_id': 'tsk-1',
                  'taskCode': 'TSK-1',
                  'title': 'Device QC',
                  'category': 'Device Inspection',
                  'subCategory': 'Final QC',
                  'priority': 'High',
                  'status': 'Complete',
                  'iirNumber': 'IIR/DEV/1',
                },
              }),
              200,
            );
          }
          if (request.method == 'GET' && request.url.path.endsWith('/tasks')) {
            return http.Response(jsonEncode({'data': []}), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final ctrl = StreamController<List<ConnectivityResult>>.broadcast();
      final connectivity = ConnectivityService(
        healthCheck: () async => serverUp,
        connectivityStream: ctrl.stream,
        observeLifecycle: false,
      );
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
      return (storage: storage, auth: auth, tasks: tasks, users: users);
    }

    testWidgets(
        'saves draft on PopScope back, isolates per user, and clears only on server confirmation',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      const task = InspectionTask(
        id: 'tsk-1',
        taskCode: 'TSK-1',
        title: 'Device QC',
        category: 'Device Inspection',
        subCategory: 'Final QC',
        priority: 'High',
        status: 'In Progress',
        reference: 'IIR/DEV/1',
        deviceModel: 'QF-900',
        serialNumber: 'QF900-001',
      );

      // User A opens IIR, edits remarks, and pops back
      final harnessA = await createHarness(
        email: 'usera@sectorqube.com',
        serverUp: true,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: harnessA.storage),
            ChangeNotifierProvider.value(value: harnessA.auth),
            ChangeNotifierProvider.value(value: harnessA.tasks),
            ChangeNotifierProvider.value(value: harnessA.users),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const IirScreen(task: task)),
                  ),
                  child: const Text('Open IIR'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open IIR'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Inspector Remarks'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Inspector Remarks'),
        'User A unsaved notes',
      );
      await tester.pump();

      // Trigger back navigation -> PopScope saves draft locally
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Saved locally'), findsOneWidget);
      await tester.pumpAndSettle();

      final draftA = await harnessA.storage.readIirDraft(
        'tsk-1',
        userScope: 'usera@sectorqube.com',
      );
      expect(draftA, isNotNull);
      expect(draftA!['remarks'], 'User A unsaved notes');

      // User B should NOT see User A's draft
      final draftB = await harnessA.storage.readIirDraft(
        'tsk-1',
        userScope: 'userb@sectorqube.com',
      );
      expect(draftB, isNull);

      // Reopen as User A -> draft is restored
      await tester.tap(find.text('Open IIR'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Inspector Remarks'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('User A unsaved notes'), findsOneWidget);

      // Submit to server -> draft is cleared upon server confirmation
      await tester.scrollUntilVisible(
        find.text('Complete IIR'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Complete IIR'));
      await tester.pumpAndSettle();

      final clearedDraftA = await harnessA.storage.readIirDraft(
        'tsk-1',
        userScope: 'usera@sectorqube.com',
      );
      expect(clearedDraftA, isNull);
    });
  });
}

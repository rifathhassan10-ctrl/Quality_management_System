import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quality_management_system/core/network/connectivity_service.dart';
import 'package:quality_management_system/core/storage/local_storage_service.dart';
import 'package:quality_management_system/repositories/task_repository.dart';
import 'package:quality_management_system/repositories/user_repository.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';
import 'package:quality_management_system/state/auth_provider.dart';
import 'package:quality_management_system/state/task_provider.dart';
import 'package:quality_management_system/state/user_provider.dart';

class _MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

Future<ConnectivityService> _makeConnectivity({required bool reachable}) async {
  final ctrl = StreamController<List<ConnectivityResult>>.broadcast();
  final service = ConnectivityService(
    healthCheck: () async => reachable,
    connectivityStream: ctrl.stream,
    observeLifecycle: false,
  );
  await service.initialize();
  return service;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthProvider — secure storage & 401 session expiry', () {
    test('clears session and sets message on 401 unauthorized response',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemorySecureStore());

      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'token': 'jwt-abc',
                  'user': {
                    '_id': 'u1',
                    'name': 'Poovendran Hari',
                    'email': 'poovendranhari@gmail.com',
                    'role': 'Administration',
                    'designation': 'Head of Quality',
                  },
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'message': 'Token expired'}), 401);
        }),
      );

      final auth = AuthProvider(api, AuthService(api), storage: storage);
      addTearDown(auth.dispose);

      final ok = await auth.loginWithEmail('poovendranhari@gmail.com', '123456');
      expect(ok, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(await storage.readTokenWithMigration(), 'jwt-abc');

      await expectLater(api.get('/tasks'), throwsA(isA<ApiException>()));
      expect(auth.isAuthenticated, isFalse);
      expect(auth.errorMessage, 'Your session has expired. Please log in again.');
      expect(await storage.readTokenWithMigration(), isNull);
    });
  });

  group('TaskProvider — deduplication, debounce, sorting & rollback', () {
    test('deduplicates concurrent loadTasks calls into one HTTP request',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemorySecureStore());
      final connectivity = await _makeConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      var getCount = 0;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/tasks')) {
            getCount++;
            await Future<void>.delayed(const Duration(milliseconds: 30));
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    '_id': 't1',
                    'taskCode': 'TSK-1',
                    'title': 'Alpha Check',
                    'category': 'Device Inspection',
                    'subCategory': 'Final QC',
                    'priority': 'High',
                    'status': 'To Do',
                    'iirNumber': 'IIR/1',
                    'dueDate': '2026-12-05',
                  },
                  {
                    '_id': 't2',
                    'taskCode': 'TSK-2',
                    'title': 'Beta Check',
                    'category': 'Inward Inspection',
                    'subCategory': 'Mechanical components Inward',
                    'priority': 'Critical',
                    'status': 'In Progress',
                    'iirNumber': 'IIR/2',
                    'dueDate': '2026-12-02',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final provider = TaskProvider(
        TaskRepository(
          taskService: TaskService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      addTearDown(provider.dispose);

      await Future.wait([
        provider.loadTasks(),
        provider.loadTasks(),
        provider.loadTasks(),
      ]);

      expect(getCount, 1);
      expect(provider.tasks, hasLength(2));

      // Debounced search
      provider.setSearchQueryDebounced(
        'Beta',
        delay: const Duration(milliseconds: 20),
      );
      expect(provider.filteredTasks, hasLength(2));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(provider.filteredTasks, hasLength(1));
      expect(provider.filteredTasks.single.id, 't2');

      // Sort by priority
      provider.setSearchQuery('');
      provider.setSortOption(TaskSortOption.priority);
      expect(provider.filteredTasks.first.priority, 'Critical');
    });

    test('rolls back status and sets error when server rejects update',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemorySecureStore());
      final connectivity = await _makeConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      final api = ApiClient(
        client: MockClient((request) async {
          if (request.method == 'GET' && request.url.path.endsWith('/tasks')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    '_id': 't1',
                    'taskCode': 'TSK-1',
                    'title': 'Torque Check',
                    'category': 'Device Inspection',
                    'subCategory': 'Intermediate QC',
                    'priority': 'Medium',
                    'status': 'To Do',
                    'iirNumber': 'IIR/1',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'message': 'Not allowed'}),
            403,
          );
        }),
      );

      final provider = TaskProvider(
        TaskRepository(
          taskService: TaskService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      addTearDown(provider.dispose);

      await provider.loadTasks();
      expect(provider.tasks.single.status, 'To Do');

      await expectLater(
        provider.updateTaskStatus('t1', 'Complete'),
        throwsA(isA<ApiException>()),
      );
      expect(provider.tasks.single.status, 'To Do');
      expect(provider.error, 'Not allowed');
    });
  });

  group('UserProvider — deduplication & debounced search', () {
    test('deduplicates concurrent loadUsers calls and filters debounced search',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemorySecureStore());
      final connectivity = await _makeConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      var getCount = 0;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/users')) {
            getCount++;
            await Future<void>.delayed(const Duration(milliseconds: 25));
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    '_id': 'u1',
                    'name': 'Poovendran Hari',
                    'email': 'poovendranhari@gmail.com',
                    'role': 'Administration',
                    'designation': 'Head of Quality',
                  },
                  {
                    '_id': 'u2',
                    'name': 'Arun Prakash',
                    'email': 'arun@sectorqube.com',
                    'role': 'QC Inspector',
                    'designation': 'Inspector',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final provider = UserProvider(
        UserRepository(
          userService: UserService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      addTearDown(provider.dispose);

      await Future.wait([provider.loadUsers(), provider.loadUsers()]);
      expect(getCount, 1);
      expect(provider.filteredUsers, hasLength(2));

      provider.setSearchQueryDebounced(
        'Arun',
        delay: const Duration(milliseconds: 20),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(provider.filteredUsers, hasLength(1));
      expect(provider.filteredUsers.single.name, 'Arun Prakash');
    });
  });

  group('Step 3 regression checks — polling coordinator & logout race', () {
    test(
        'polling coordinator refreshes only when authed, foreground, and reachable; triggers one refresh on restore without overlapping',
        () async {
      final ctrl = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(ctrl.close);

      var apiHealthy = false;
      final connectivity = ConnectivityService(
        healthCheck: () async => apiHealthy,
        connectivityStream: ctrl.stream,
        pollingInterval: const Duration(milliseconds: 60),
        observeLifecycle: false,
      );
      addTearDown(connectivity.dispose);
      await connectivity.initialize();

      var activeTicks = 0;
      var maxConcurrentTicks = 0;
      var totalTicks = 0;

      connectivity.configurePolling(
        enabled: true,
        onPollTick: () async {
          totalTicks++;
          activeTicks++;
          if (activeTicks > maxConcurrentTicks) {
            maxConcurrentTicks = activeTicks;
          }
          await Future<void>.delayed(const Duration(milliseconds: 35));
          activeTicks--;
        },
      );

      // Not reachable yet -> no polling
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(connectivity.isPollingActive, isFalse);
      expect(totalTicks, 0);

      // Become reachable -> 1 immediate refresh + timer active
      apiHealthy = true;
      await connectivity.verifyApiReachability();
      await Future<void>.delayed(const Duration(milliseconds: 45));
      expect(connectivity.isPollingActive, isTrue);
      expect(totalTicks, greaterThanOrEqualTo(1));
      expect(maxConcurrentTicks, 1);

      // Backgrounded -> polling pauses immediately
      connectivity.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(connectivity.isPollingActive, isFalse);
      final ticksWhilePaused = totalTicks;
      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(totalTicks, ticksWhilePaused);

      // Restored to foreground -> triggers 1 immediate refresh + resumes schedule
      connectivity.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(const Duration(milliseconds: 45));
      expect(connectivity.isPollingActive, isTrue);
      expect(totalTicks, greaterThan(ticksWhilePaused));
      expect(maxConcurrentTicks, 1);
    });

    test(
        'requests started before logout cannot repopulate state after logout or user switch',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _MemorySecureStore());
      final connectivity = await _makeConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      final userATasksCompleter = Completer<http.Response>();
      final userAUsersCompleter = Completer<http.Response>();
      var isUserB = false;

      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/tasks')) {
            if (!isUserB) return userATasksCompleter.future;
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    '_id': 'b-1',
                    'taskCode': 'TSK-B',
                    'title': 'User B Task',
                    'category': 'Device Inspection',
                    'subCategory': 'Final QC',
                    'priority': 'High',
                    'status': 'To Do',
                    'iirNumber': 'IIR/B1',
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/users')) {
            if (!isUserB) return userAUsersCompleter.future;
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    '_id': 'u-b',
                    'name': 'User B',
                    'email': 'b@sectorqube.com',
                    'role': 'Administration',
                    'designation': 'Admin',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final taskProvider = TaskProvider(
        TaskRepository(
          taskService: TaskService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      final userProvider = UserProvider(
        UserRepository(
          userService: UserService(api),
          storage: storage,
          connectivity: connectivity,
        ),
      );
      addTearDown(taskProvider.dispose);
      addTearDown(userProvider.dispose);

      // User A starts in-flight loads
      final loadA1 = taskProvider.loadTasks();
      final loadA2 = userProvider.loadUsers();

      // User A logs out
      taskProvider.clearAll();
      userProvider.clearAll();
      expect(taskProvider.tasks, isEmpty);
      expect(userProvider.users, isEmpty);

      // User B signs in and loads User B's data
      isUserB = true;
      await Future.wait([
        taskProvider.loadTasks(),
        userProvider.loadUsers(),
      ]);
      expect(taskProvider.tasks.single.id, 'b-1');
      expect(userProvider.users.single.id, 'u-b');

      // User A's delayed responses arrive after User B is active
      userATasksCompleter.complete(
        http.Response(
          jsonEncode({
            'data': [
              {
                '_id': 'a-1',
                'taskCode': 'TSK-A',
                'title': 'Stale User A Task',
                'category': 'Inward Inspection',
                'subCategory': 'Mechanical components Inward',
                'priority': 'Low',
                'status': 'To Do',
                'iirNumber': 'IIR/A1',
              },
            ],
          }),
          200,
        ),
      );
      userAUsersCompleter.complete(
        http.Response(
          jsonEncode({
            'data': [
              {
                '_id': 'u-a',
                'name': 'User A',
                'email': 'a@sectorqube.com',
                'role': 'QC Inspector',
                'designation': 'Inspector',
              },
            ],
          }),
          200,
        ),
      );

      await Future.wait([loadA1, loadA2]);

      // State still belongs strictly to User B
      expect(taskProvider.tasks, hasLength(1));
      expect(taskProvider.tasks.single.id, 'b-1');
      expect(userProvider.users, hasLength(1));
      expect(userProvider.users.single.id, 'u-b');
    });
  });
}

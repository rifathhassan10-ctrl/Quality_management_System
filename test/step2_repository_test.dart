import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quality_management_system/core/network/connectivity_service.dart';
import 'package:quality_management_system/core/storage/local_storage_service.dart';
import 'package:quality_management_system/models/task.dart';
import 'package:quality_management_system/repositories/task_repository.dart';
import 'package:quality_management_system/repositories/user_repository.dart';
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/task_service.dart';
import 'package:quality_management_system/services/user_service.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

Future<ConnectivityService> _createConnectivity({
  required bool reachable,
}) async {
  final controller = StreamController<List<ConnectivityResult>>.broadcast();
  final service = ConnectivityService(
    healthCheck: () async => reachable,
    connectivityStream: controller.stream,
    observeLifecycle: false,
  );
  await service.initialize();
  return service;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('InspectionTask parsing & payload isolation', () {
    test('parses acceptedAt, acceptedByName, createdBy and handles missing/null',
        () {
      final full = InspectionTask.fromJson({
        '_id': 't1',
        'taskCode': 'TSK-101',
        'title': 'Torque Check',
        'category': 'Device Inspection',
        'subCategory': 'Intermediate QC',
        'priority': 'High',
        'status': 'In Progress',
        'iirNumber': 'IIR/DEV/001',
        'acceptedAt': '2026-12-01T10:15:30.000Z',
        'acceptedByName': 'Poovendran Hari',
        'createdBy': 'poovendranhari@gmail.com',
        'updatedAt': '2026-12-01T10:20:00.000Z',
      });

      expect(full.acceptedAt, DateTime.parse('2026-12-01T10:15:30.000Z'));
      expect(full.acceptedByName, 'Poovendran Hari');
      expect(full.createdBy, 'poovendranhari@gmail.com');

      final legacy = InspectionTask.fromJson({
        '_id': 't2',
        'taskCode': 'TSK-102',
        'title': 'Legacy Record',
        'acceptedAt': null,
      });

      expect(legacy.acceptedAt, isNull);
      expect(legacy.acceptedByName, isNull);
      expect(legacy.createdBy, isNull);

      final modified = full.copyWith(syncState: SyncState.savedLocally);
      final serialized = modified.toJson();
      expect(serialized.containsKey('syncState'), isFalse);
    });
  });

  group('ApiClient — 401 handling & error mapping', () {
    test('invokes onUnauthorized on 401 and throws ApiException', () async {
      var unauthorizedTriggered = false;
      final client = ApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'JWT expired'}),
            401,
          ),
        ),
        onUnauthorized: () {
          unauthorizedTriggered = true;
        },
      );

      await expectLater(
        client.get('/tasks'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'JWT expired'),
        ),
      );
      expect(unauthorizedTriggered, isTrue);
    });

    test('maps 403 and SocketException to clear ApiExceptions', () async {
      final forbiddenClient = ApiClient(
        client: MockClient((_) async => http.Response('', 403)),
      );
      await expectLater(
        forbiddenClient.delete('/tasks/1'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'You do not have permission to perform this action.',
          ),
        ),
      );

      final offlineClient = ApiClient(
        client: MockClient((_) async => throw const SocketException('No net')),
      );
      await expectLater(
        offlineClient.get('/tasks'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isNetworkError, 'isNetworkError', isTrue),
        ),
      );
    });
  });

  group('TaskRepository — cache fallback, stale guard & optimistic rollback', () {
    test('falls back to cached tasks when API is unreachable', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _InMemorySecureStore());
      await storage.cacheTasks([
        {
          '_id': 'cached-1',
          'taskCode': 'TSK-999',
          'title': 'Cached Inspection',
          'category': 'Device Inspection',
          'subCategory': 'Final QC',
          'priority': 'Medium',
          'status': 'In Progress',
          'iirNumber': 'IIR/DEV/999',
        },
      ]);

      final connectivity = await _createConnectivity(reachable: false);
      addTearDown(connectivity.dispose);

      final api = ApiClient(
        client: MockClient((_) async => throw const SocketException('Offline')),
      );
      final repo = TaskRepository(
        taskService: TaskService(api),
        storage: storage,
        connectivity: connectivity,
      );

      final res = await repo.fetchTasks();
      expect(res.isFromCache, isTrue);
      expect(res.tasks, hasLength(1));
      expect(res.tasks.first.id, 'cached-1');
      expect(res.tasks.first.syncState, SyncState.savedLocally);
    });

    test('protects newer task data from stale server responses using updatedAt',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _InMemorySecureStore());
      final connectivity = await _createConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      final newerTask = InspectionTask(
        id: 't-1',
        taskCode: 'TSK-1',
        title: 'Fresh Local Task',
        category: 'Device Inspection',
        subCategory: 'Final QC',
        priority: 'High',
        status: 'Review',
        reference: 'IIR/1',
        updatedAt: DateTime.parse('2026-12-10T12:00:00Z'),
      );

      final api = ApiClient(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': 't-1',
                  'taskCode': 'TSK-1',
                  'title': 'Stale Server Task',
                  'category': 'Device Inspection',
                  'subCategory': 'Final QC',
                  'priority': 'High',
                  'status': 'To Do',
                  'iirNumber': 'IIR/1',
                  'updatedAt': '2026-12-10T11:00:00Z',
                },
              ],
            }),
            200,
          );
        }),
      );

      final repo = TaskRepository(
        taskService: TaskService(api),
        storage: storage,
        connectivity: connectivity,
      );

      final res = await repo.fetchTasks(currentTasks: [newerTask]);
      expect(res.isFromCache, isFalse);
      expect(res.tasks.single.status, 'Review');
      expect(res.tasks.single.title, 'Fresh Local Task');
    });

    test('rolls back optimistic status update when server rejects', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _InMemorySecureStore());
      final connectivity = await _createConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      final previousTask = InspectionTask(
        id: 't-1',
        taskCode: 'TSK-1',
        title: 'Device Check',
        category: 'Device Inspection',
        subCategory: 'Intermediate QC',
        priority: 'Medium',
        status: 'To Do',
        reference: 'IIR/1',
      );

      var currentTask = previousTask;
      final api = ApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Transition not allowed'}),
            403,
          ),
        ),
      );
      final repo = TaskRepository(
        taskService: TaskService(api),
        storage: storage,
        connectivity: connectivity,
      );

      await expectLater(
        repo.updateTaskStatusOptimistic(
          previousTask: previousTask,
          newStatus: 'Complete',
          onOptimisticUpdate: (t) => currentTask = t,
          onRollback: (t) => currentTask = t,
        ),
        throwsA(isA<ApiException>()),
      );

      expect(currentTask.status, 'To Do');
      expect(currentTask.syncState, SyncState.synced);
    });
  });

  group('UserRepository — cache fallback & post-mutation refresh', () {
    test('refreshes user list from backend after successful mutation', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _InMemorySecureStore());
      final connectivity = await _createConnectivity(reachable: true);
      addTearDown(connectivity.dispose);

      var usersOnServer = [
        {
          '_id': 'u1',
          'name': 'Poovendran Hari',
          'email': 'poovendranhari@gmail.com',
          'role': 'Administration',
          'designation': 'Head of Quality',
        },
      ];

      final api = ApiClient(
        client: MockClient((request) async {
          if (request.method == 'POST' && request.url.path.endsWith('/users')) {
            final newUser = {
              '_id': 'u2',
              'name': 'New Inspector',
              'email': 'inspector@sectorqube.com',
              'role': 'QC Inspector',
              'designation': 'Inspector',
            };
            usersOnServer = [...usersOnServer, newUser];
            return http.Response(jsonEncode({'data': newUser}), 201);
          }
          if (request.method == 'GET' && request.url.path.endsWith('/users')) {
            return http.Response(jsonEncode({'data': usersOnServer}), 200);
          }
          return http.Response('{}', 404);
        }),
      );

      final repo = UserRepository(
        userService: UserService(api),
        storage: storage,
        connectivity: connectivity,
      );

      final refreshed = await repo.createUser({
        'name': 'New Inspector',
        'email': 'inspector@sectorqube.com',
        'role': 'QC Inspector',
        'designation': 'Inspector',
      });
      expect(refreshed, hasLength(2));
      expect(await storage.readCachedUsers(), hasLength(2));
    });
  });
}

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
import 'package:quality_management_system/services/api_client.dart';
import 'package:quality_management_system/services/auth_service.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  _InMemorySecureStore({this.corruptReadback = false});

  final Map<String, String> _data = {};
  final bool corruptReadback;

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }

  @override
  Future<String?> read(String key) async {
    if (corruptReadback && _data.containsKey(key)) {
      return 'corrupted-or-mismatch';
    }
    return _data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStorageService — JWT migration', () {
    test('migrates legacy token after verifying secure readback and deletes old key',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.tokenKey: 'legacy-jwt-123',
      });
      final secureStore = _InMemorySecureStore();
      final storage = LocalStorageService(secureStore: secureStore);

      final migrated = await storage.readTokenWithMigration();
      expect(migrated, 'legacy-jwt-123');
      expect(await secureStore.read(LocalStorageService.tokenKey),
          'legacy-jwt-123');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(LocalStorageService.tokenKey), isNull);
    });

    test('retains legacy token in SharedPreferences if secure readback verification fails',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageService.tokenKey: 'legacy-jwt-123',
      });
      final secureStore = _InMemorySecureStore(corruptReadback: true);
      final storage = LocalStorageService(secureStore: secureStore);

      final result = await storage.readTokenWithMigration();
      expect(result, 'legacy-jwt-123');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(LocalStorageService.tokenKey), 'legacy-jwt-123');
    });
  });

  group('LocalStorageService — local draft persistence', () {
    test('saves, restores, and clears Create Task and IIR drafts locally',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(secureStore: _InMemorySecureStore());

      await storage.saveCreateTaskDraft({
        'title': 'Unit Burn-In Check',
        'category': 'Device Inspection',
        'subCategory': 'Final QC',
        'serialNumber': 'QF900-001',
      });
      final taskDraft = await storage.readCreateTaskDraft();
      expect(taskDraft, isNotNull);
      expect(taskDraft!['title'], 'Unit Burn-In Check');
      expect(taskDraft['serialNumber'], 'QF900-001');

      await storage.clearCreateTaskDraft();
      expect(await storage.readCreateTaskDraft(), isNull);

      await storage.saveIirDraft('tsk-56164', {
        'deviceSerialNumber': 'QF400X-2612-0084',
        'sampledQty': 5,
        'acceptedQty': 5,
        'rejectedQty': 0,
        'disposition': 'Accepted',
      });
      final iirDraft = await storage.readIirDraft('tsk-56164');
      expect(iirDraft, isNotNull);
      expect(iirDraft!['deviceSerialNumber'], 'QF400X-2612-0084');
      expect(iirDraft['disposition'], 'Accepted');

      await storage.clearIirDraft('tsk-56164');
      expect(await storage.readIirDraft('tsk-56164'), isNull);
    });
  });

  group('ConnectivityService — API reachability via GET /api/health', () {
    test('network connection alone does not mark API reachable when /health fails',
        () async {
      final controller = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(controller.close);

      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, endsWith('/health'));
          return http.Response(
            jsonEncode({'status': 'error', 'database': 'disconnected'}),
            503,
          );
        }),
      );
      final authService = AuthService(api);

      final connectivity = ConnectivityService(
        healthCheck: authService.checkHealth,
        connectivityStream: controller.stream,
        observeLifecycle: false,
      );
      addTearDown(connectivity.dispose);

      await connectivity.initialize();
      expect(connectivity.hasNetwork, isTrue);
      expect(connectivity.isApiReachable, isFalse);

      // Even after a wifi connectivity event, failing /health keeps API unreachable
      controller.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(connectivity.hasNetwork, isTrue);
      expect(connectivity.isApiReachable, isFalse);
    });

    test('marks API reachable only when network is up and GET /api/health returns ok',
        () async {
      final controller = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(controller.close);

      var healthy = false;
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, endsWith('/health'));
          if (!healthy) {
            throw const SocketException('Backend unreachable');
          }
          return http.Response(
            jsonEncode({'status': 'ok', 'database': 'connected'}),
            200,
          );
        }),
      );
      final authService = AuthService(api);

      final connectivity = ConnectivityService(
        healthCheck: authService.checkHealth,
        connectivityStream: controller.stream,
        observeLifecycle: false,
      );
      addTearDown(connectivity.dispose);

      await connectivity.initialize();
      expect(connectivity.isApiReachable, isFalse);

      healthy = true;
      final reachable = await connectivity.verifyApiReachability();
      expect(reachable, isTrue);
      expect(connectivity.isApiReachable, isTrue);

      // Dropping network transport immediately marks API unreachable
      controller.add([ConnectivityResult.none]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(connectivity.hasNetwork, isFalse);
      expect(connectivity.isApiReachable, isFalse);
    });
  });
}

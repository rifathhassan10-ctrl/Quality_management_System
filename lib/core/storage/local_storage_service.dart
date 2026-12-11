import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction over secure key-value storage to allow deterministic testing.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Mobile-only local storage for:
/// 1. Secure JWT token persistence with verified migration from SharedPreferences.
/// 2. Read-only offline caching of previously fetched tasks and users.
/// 3. Local-only form draft preservation (Create Task & IIR).
///
/// NOTE: Automatic offline PATCH/PUT/POST retry queues are intentionally omitted
/// until backend idempotency and stale-data behavior are verified.
class LocalStorageService {
  LocalStorageService({SecureKeyValueStore? secureStore})
      : _secureStore = secureStore ?? FlutterSecureKeyValueStore();

  final SecureKeyValueStore _secureStore;

  static const String tokenKey = 'qualiflow_jwt_token';
  static const String _cachedTasksKey = 'qualiflow_cached_tasks_v1';
  static const String _cachedTasksSyncedAtKey =
      'qualiflow_cached_tasks_synced_at_v1';
  static const String _cachedUsersKey = 'qualiflow_cached_users_v1';
  static const String _cachedUsersSyncedAtKey =
      'qualiflow_cached_users_synced_at_v1';
  static const String _iirDraftPrefix = 'qualiflow_iir_draft_v1_';
  static const String _createTaskDraftKey = 'qualiflow_create_task_draft_v1';

  /// Reads the JWT from secure storage. If missing, migrates any legacy token
  /// from [SharedPreferences], verifies the written value matches, and only
  /// then deletes the legacy [SharedPreferences] entry.
  Future<String?> readTokenWithMigration() async {
    final secureToken = await _secureStore.read(tokenKey);
    if (secureToken != null && secureToken.isNotEmpty) {
      return secureToken;
    }

    final prefs = await SharedPreferences.getInstance();
    final legacyToken = prefs.getString(tokenKey);
    if (legacyToken == null || legacyToken.isEmpty) {
      return null;
    }

    await _secureStore.write(tokenKey, legacyToken);
    final verified = await _secureStore.read(tokenKey);
    if (verified == legacyToken) {
      await prefs.remove(tokenKey);
      return verified;
    }
    // Preserve existing session in SharedPreferences if secure verification fails.
    return legacyToken;
  }

  Future<void> writeToken(String token) async {
    await _secureStore.write(tokenKey, token);
  }

  Future<void> clearToken() async {
    await _secureStore.delete(tokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
  }

  // --- Cached Tasks ---

  Future<void> cacheTasks(List<Map<String, dynamic>> tasksJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedTasksKey, jsonEncode(tasksJson));
    await prefs.setString(
      _cachedTasksSyncedAtKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<List<Map<String, dynamic>>> readCachedTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedTasksKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<DateTime?> readTasksSyncedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedTasksSyncedAtKey);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // --- Cached Users ---

  Future<void> cacheUsers(List<Map<String, dynamic>> usersJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedUsersKey, jsonEncode(usersJson));
    await prefs.setString(
      _cachedUsersSyncedAtKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<List<Map<String, dynamic>>> readCachedUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedUsersKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return const [];
  }

  // --- Local Form Drafts (User-scoped, never auto-submitted) ---

  String _scopedIirKey(String taskId, String? userScope) {
    final scope = (userScope ?? '').trim().toLowerCase();
    return scope.isEmpty
        ? '$_iirDraftPrefix$taskId'
        : '$_iirDraftPrefix${scope}_$taskId';
  }

  String _scopedCreateTaskKey(String? userScope) {
    final scope = (userScope ?? '').trim().toLowerCase();
    return scope.isEmpty
        ? _createTaskDraftKey
        : '${_createTaskDraftKey}_$scope';
  }

  Future<void> saveIirDraft(
    String taskId,
    Map<String, dynamic> draft, {
    String? userScope,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scopedIirKey(taskId, userScope), jsonEncode(draft));
  }

  Future<Map<String, dynamic>?> readIirDraft(
    String taskId, {
    String? userScope,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedIirKey(taskId, userScope));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  Future<void> clearIirDraft(String taskId, {String? userScope}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_scopedIirKey(taskId, userScope));
  }

  Future<void> saveCreateTaskDraft(
    Map<String, dynamic> draft, {
    String? userScope,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _scopedCreateTaskKey(userScope),
      jsonEncode(draft),
    );
  }

  Future<Map<String, dynamic>?> readCreateTaskDraft({
    String? userScope,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scopedCreateTaskKey(userScope));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  Future<void> clearCreateTaskDraft({String? userScope}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_scopedCreateTaskKey(userScope));
  }
}

import '../config/app_config.dart';
import '../models/role.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'mock_seed_service.dart';

class UserService {
  UserService(this._api);

  final ApiClient _api;

  Future<List<AppUser>> fetchUsers() async {
    try {
      final res = await _api.get('/users');
      final list = (res['data'] as List?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(AppUser.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      return List<AppUser>.from(MockSeedService.instance.users);
    }
  }

  Future<AppUser> createUser(Map<String, dynamic> payload) async {
    try {
      final res = await _api.post('/users', body: payload);
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return AppUser.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final email = (payload['email'] ?? '').toString().trim();
      final exists = MockSeedService.instance.users.any(
        (u) => u.email.toLowerCase() == email.toLowerCase(),
      );
      if (exists) {
        throw const ApiException('A user with this email already exists',
            statusCode: 409);
      }
      final newUser = AppUser(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        name: (payload['name'] ?? '').toString().trim(),
        email: email,
        role: QmsRole.fromString(payload['role']?.toString()),
        designation: (payload['designation'] ?? '').toString().trim(),
        dateOfJoining: payload['dateOfJoining']?.toString(),
        hasLoggedIn: false,
      );
      MockSeedService.instance.users.add(newUser);
      MockSeedService.instance.registerUserPassword(
        email,
        (payload['password'] ?? '123456').toString(),
      );
      return newUser;
    }
  }

  Future<AppUser> updateUser(String id, Map<String, dynamic> payload) async {
    try {
      final res = await _api.patch('/users/$id', body: payload);
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return AppUser.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final idx = MockSeedService.instance.users.indexWhere((u) => u.id == id);
      if (idx == -1) throw const ApiException('User not found', statusCode: 404);
      final current = MockSeedService.instance.users[idx];
      final updated = current.copyWith(
        name: payload['name']?.toString() ?? current.name,
        email: payload['email']?.toString() ?? current.email,
        role: payload['role'] != null
            ? QmsRole.fromString(payload['role'].toString())
            : current.role,
        designation: payload['designation']?.toString() ?? current.designation,
        dateOfJoining:
            payload['dateOfJoining']?.toString() ?? current.dateOfJoining,
      );
      MockSeedService.instance.users[idx] = updated;
      if (payload['password'] != null &&
          payload['password'].toString().isNotEmpty) {
        MockSeedService.instance.setPassword(
          updated.email,
          payload['password'].toString(),
        );
      }
      return updated;
    }
  }

  Future<AppUser> updateUserRole(String id, QmsRole role) async {
    try {
      final res = await _api.patch(
        '/users/$id/role',
        body: {'role': role.label},
      );
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return AppUser.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      return updateUser(id, {'role': role.label});
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      await _api.delete('/users/$id');
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      MockSeedService.instance.users.removeWhere((u) => u.id == id);
    }
  }
}

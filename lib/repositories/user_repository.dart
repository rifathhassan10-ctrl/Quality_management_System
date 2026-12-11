import '../core/network/connectivity_service.dart';
import '../core/storage/local_storage_service.dart';
import '../models/role.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/user_service.dart';

class UserFetchResult {
  const UserFetchResult({
    required this.users,
    required this.isFromCache,
  });

  final List<AppUser> users;
  final bool isFromCache;
}

/// Coordinates [UserService], [LocalStorageService], and [ConnectivityService].
///
/// - Verifies API reachability before fetching.
/// - Supports offline reads from cached user data.
/// - Refreshes user data from the backend after successful mutations.
class UserRepository {
  UserRepository({
    required UserService userService,
    required LocalStorageService storage,
    required ConnectivityService connectivity,
  })  : _userService = userService,
        _storage = storage,
        _connectivity = connectivity;

  final UserService _userService;
  final LocalStorageService _storage;
  final ConnectivityService _connectivity;

  Future<UserFetchResult> fetchUsers() async {
    final reachable = _connectivity.isApiReachable ||
        await _connectivity.verifyApiReachability();

    if (!reachable) {
      return _readFromCache();
    }

    try {
      final users = await _userService.fetchUsers();
      await _storage.cacheUsers(users.map((u) => u.toJson()).toList());
      return UserFetchResult(users: users, isFromCache: false);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        return _readFromCache();
      }
      rethrow;
    }
  }

  Future<UserFetchResult> _readFromCache() async {
    final cachedJson = await _storage.readCachedUsers();
    return UserFetchResult(
      users: cachedJson.map(AppUser.fromJson).toList(),
      isFromCache: true,
    );
  }

  Future<List<AppUser>> createUser(Map<String, dynamic> payload) async {
    await _userService.createUser(payload);
    final refreshed = await fetchUsers();
    return refreshed.users;
  }

  Future<List<AppUser>> updateUser(
    String id,
    Map<String, dynamic> payload,
  ) async {
    await _userService.updateUser(id, payload);
    final refreshed = await fetchUsers();
    return refreshed.users;
  }

  Future<List<AppUser>> updateUserRole(String id, QmsRole role) async {
    await _userService.updateUserRole(id, role);
    final refreshed = await fetchUsers();
    return refreshed.users;
  }

  Future<List<AppUser>> deleteUser(String id) async {
    await _userService.deleteUser(id);
    final refreshed = await fetchUsers();
    return refreshed.users;
  }
}

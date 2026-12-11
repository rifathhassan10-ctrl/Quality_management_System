import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/role.dart';
import '../models/user.dart';
import '../repositories/user_repository.dart';

class UserProvider extends ChangeNotifier {
  UserProvider(this._userRepository);

  final UserRepository _userRepository;

  List<AppUser> _users = [];
  bool _isLoading = false;
  bool _isFromCache = false;
  String? _error;
  String _searchQuery = '';
  String _roleFilter = 'All Roles';

  Timer? _searchDebounce;
  Future<void>? _inFlightLoad;
  int _sessionEpoch = 0;
  bool _disposed = false;

  List<AppUser> get users => _users;
  bool get isLoading => _isLoading;
  bool get isFromCache => _isFromCache;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;

  List<AppUser> get filteredUsers {
    final q = _searchQuery.trim().toLowerCase();
    return _users.where((user) {
      final matchesRole =
          _roleFilter == 'All Roles' || user.role.label == _roleFilter;
      if (!matchesRole) return false;
      if (q.isEmpty) return true;
      return user.name.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q) ||
          user.designation.toLowerCase().contains(q) ||
          user.role.label.toLowerCase().contains(q);
    }).toList();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchDebounce?.cancel();
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotify();
  }

  void setSearchQueryDebounced(
    String query, {
    Duration delay = const Duration(milliseconds: 300),
  }) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(delay, () {
      if (_disposed || _searchQuery == query) return;
      _searchQuery = query;
      _safeNotify();
    });
  }

  void setRoleFilter(String role) {
    if (_roleFilter == role) return;
    _roleFilter = role;
    _safeNotify();
  }

  Future<void> loadUsers({bool silent = false}) {
    final existing = _inFlightLoad;
    if (existing != null) return existing;
    final epoch = _sessionEpoch;
    late final Future<void> future;
    future = _runLoadUsers(silent: silent, epoch: epoch).whenComplete(() {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    });
    _inFlightLoad = future;
    return future;
  }

  Future<void> _runLoadUsers({
    required bool silent,
    required int epoch,
  }) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      _safeNotify();
    }

    try {
      final result = await _userRepository.fetchUsers();
      if (epoch != _sessionEpoch || _disposed) return;
      _users = result.users;
      _isFromCache = result.isFromCache;
      _error = null;
    } catch (e) {
      if (epoch != _sessionEpoch || _disposed) return;
      _error = e.toString();
    } finally {
      if (epoch == _sessionEpoch && !_disposed) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> createUser(Map<String, dynamic> payload) async {
    final epoch = _sessionEpoch;
    final refreshed = await _userRepository.createUser(payload);
    if (epoch != _sessionEpoch || _disposed) return;
    _users = refreshed;
    _isFromCache = false;
    _safeNotify();
  }

  Future<void> updateUser(String id, Map<String, dynamic> payload) async {
    final epoch = _sessionEpoch;
    final refreshed = await _userRepository.updateUser(id, payload);
    if (epoch != _sessionEpoch || _disposed) return;
    _users = refreshed;
    _isFromCache = false;
    _safeNotify();
  }

  Future<void> modifyRole(String id, QmsRole role) async {
    final epoch = _sessionEpoch;
    final refreshed = await _userRepository.updateUserRole(id, role);
    if (epoch != _sessionEpoch || _disposed) return;
    _users = refreshed;
    _isFromCache = false;
    _safeNotify();
  }

  Future<void> removeUser(String id) async {
    final epoch = _sessionEpoch;
    final refreshed = await _userRepository.deleteUser(id);
    if (epoch != _sessionEpoch || _disposed) return;
    _users = refreshed;
    _isFromCache = false;
    _safeNotify();
  }

  void clearAll() {
    _sessionEpoch++;
    _inFlightLoad = null;
    _users = [];
    _isLoading = false;
    _error = null;
    _isFromCache = false;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }
}

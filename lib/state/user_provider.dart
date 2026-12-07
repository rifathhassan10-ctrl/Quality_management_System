import 'package:flutter/foundation.dart';

import '../models/role.dart';
import '../models/user.dart';
import '../services/user_service.dart';

class UserProvider extends ChangeNotifier {
  UserProvider(this._userService);

  final UserService _userService;

  List<AppUser> _users = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String _roleFilter = 'All Roles';

  List<AppUser> get users => _users;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get roleFilter => _roleFilter;

  List<AppUser> get filteredUsers {
    return _users.where((user) {
      final matchesRole =
          _roleFilter == 'All Roles' || user.role.label == _roleFilter;
      if (!matchesRole) return false;
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return user.name.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q) ||
          user.designation.toLowerCase().contains(q) ||
          user.role.label.toLowerCase().contains(q);
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setRoleFilter(String role) {
    _roleFilter = role;
    notifyListeners();
  }

  Future<void> loadUsers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _users = await _userService.fetchUsers();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createUser(Map<String, dynamic> payload) async {
    final created = await _userService.createUser(payload);
    _users = [..._users, created];
    notifyListeners();
  }

  Future<void> updateUser(String id, Map<String, dynamic> payload) async {
    final updated = await _userService.updateUser(id, payload);
    final idx = _users.indexWhere((u) => u.id == id);
    if (idx != -1) {
      _users[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> modifyRole(String id, QmsRole role) async {
    final updated = await _userService.updateUserRole(id, role);
    final idx = _users.indexWhere((u) => u.id == id);
    if (idx != -1) {
      _users[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> removeUser(String id) async {
    await _userService.deleteUser(id);
    _users.removeWhere((u) => u.id == id);
    notifyListeners();
  }
}

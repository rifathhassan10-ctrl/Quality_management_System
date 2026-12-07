import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/role.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._authService);

  final ApiClient _api;
  final AuthService _authService;

  static const _tokenKey = 'qualiflow_jwt_token';

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;
  bool _dbConnected = false;
  bool _isOfflineMode = false;
  String? _googleClientId;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get dbConnected => _dbConnected;
  bool get isOfflineMode => _isOfflineMode;
  String? get googleClientId => _googleClientId;
  String? get errorMessage => _errorMessage;
  RolePermissions get permissions =>
      _currentUser?.permissions ?? RolePermissions.forRole(QmsRole.qcInspector);

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    await checkHealth();
    final cfg = await _authService.fetchAuthConfig();
    _googleClientId = cfg.googleClientId;

    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(_tokenKey);
    if (savedToken != null && savedToken.isNotEmpty) {
      _api.setToken(savedToken);
      try {
        _currentUser = await _authService.fetchMe();
      } catch (_) {
        _api.setToken(null);
        await prefs.remove(_tokenKey);
      }
    }

    _isInitializing = false;
    notifyListeners();
  }

  Future<void> checkHealth() async {
    _dbConnected = await _authService.checkHealth();
    notifyListeners();
  }

  Future<bool> loginWithEmail(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.loginWithEmail(
        email: email,
        password: password,
      );
      _currentUser = result.user;
      _isOfflineMode = result.isOfflineFallback;
      if (!_isOfflineMode) _dbConnected = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.loginWithGoogle(
        serverClientId: _googleClientId,
      );
      _currentUser = result.user;
      _isOfflineMode = result.isOfflineFallback;
      if (!_isOfflineMode) _dbConnected = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updatePassword(String newPassword) async {
    final user = _currentUser;
    if (user == null) return;
    await _authService.updatePassword(
      email: user.email,
      newPassword: newPassword,
    );
  }

  Future<void> logout() async {
    _currentUser = null;
    _isOfflineMode = false;
    _api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}

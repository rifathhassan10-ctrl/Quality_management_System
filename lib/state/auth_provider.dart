import 'package:flutter/foundation.dart';

import '../core/storage/local_storage_service.dart';
import '../models/role.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(
    this._api,
    this._authService, {
    LocalStorageService? storage,
  }) : _storage = storage ?? LocalStorageService() {
    _api.onUnauthorized = handleUnauthorized;
  }

  final ApiClient _api;
  final AuthService _authService;
  final LocalStorageService _storage;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;
  bool _dbConnected = false;
  bool _isOfflineMode = false;
  String? _googleClientId;
  String? _errorMessage;
  bool _disposed = false;

  Future<void>? _inFlightInit;
  Future<void>? _inFlightHealth;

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

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialize() {
    return _inFlightInit ??= _runInitialize().whenComplete(() {
      _inFlightInit = null;
    });
  }

  Future<void> _runInitialize() async {
    _isInitializing = true;
    _safeNotify();

    await checkHealth();
    final cfg = await _authService.fetchAuthConfig();
    _googleClientId = cfg.googleClientId;

    final savedToken = await _storage.readTokenWithMigration();
    if (savedToken != null && savedToken.isNotEmpty) {
      _api.setToken(savedToken);
      try {
        _currentUser = await _authService.fetchMe();
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          await _clearSessionState(
            error: 'Your session has expired. Please log in again.',
          );
        } else {
          _api.setToken(null);
        }
      } catch (_) {
        _api.setToken(null);
      }
    }

    _isInitializing = false;
    _safeNotify();
  }

  Future<void> checkHealth() {
    return _inFlightHealth ??= _runCheckHealth().whenComplete(() {
      _inFlightHealth = null;
    });
  }

  Future<void> _runCheckHealth() async {
    _dbConnected = await _authService.checkHealth();
    _safeNotify();
  }

  Future<void> handleUnauthorized() async {
    if (_currentUser == null && _api.token == null) return;
    await _clearSessionState(
      error: 'Your session has expired. Please log in again.',
    );
    _safeNotify();
  }

  Future<void> _clearSessionState({String? error}) async {
    _currentUser = null;
    _isOfflineMode = false;
    _api.setToken(null);
    await _storage.clearToken();
    _errorMessage = error;
  }

  Future<bool> loginWithEmail(String email, String password) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _authService.loginWithEmail(
        email: email,
        password: password,
      );
      _currentUser = result.user;
      _isOfflineMode = result.isOfflineFallback;
      if (!_isOfflineMode) _dbConnected = true;
      await _storage.writeToken(result.token);
      _isLoading = false;
      _safeNotify();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      _safeNotify();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _authService.loginWithGoogle(
        serverClientId: _googleClientId,
      );
      _currentUser = result.user;
      _isOfflineMode = result.isOfflineFallback;
      if (!_isOfflineMode) _dbConnected = true;
      await _storage.writeToken(result.token);
      _isLoading = false;
      _safeNotify();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      _safeNotify();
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
    await _clearSessionState();
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    if (identical(_api.onUnauthorized, handleUnauthorized)) {
      _api.onUnauthorized = null;
    }
    super.dispose();
  }
}

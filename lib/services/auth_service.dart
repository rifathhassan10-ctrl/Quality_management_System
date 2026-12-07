import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';
import '../models/role.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'mock_seed_service.dart';

class AuthResult {
  const AuthResult({
    required this.token,
    required this.user,
    this.isOfflineFallback = false,
  });

  final String token;
  final AppUser user;
  final bool isOfflineFallback;
}

class AuthConfigData {
  const AuthConfigData({
    this.googleClientId,
    this.oauthConfigured = false,
  });

  final String? googleClientId;
  final bool oauthConfigured;
}

class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  static const String googleServerClientIdOverride = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  Future<bool> checkHealth() async {
    try {
      final res = await _api.get('/health');
      final status = res['status']?.toString().toLowerCase();
      final db = res['database']?.toString().toLowerCase();
      return status == 'ok' && (db == null || db == 'connected');
    } catch (_) {
      return false;
    }
  }

  Future<AuthConfigData> fetchAuthConfig() async {
    try {
      final res = await _api.get('/auth/config');
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return AuthConfigData(
        googleClientId: data['googleClientId']?.toString(),
        oauthConfigured: data['oauthConfigured'] as bool? ?? false,
      );
    } catch (_) {
      return const AuthConfigData();
    }
  }

  Future<AuthResult> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.post(
        '/auth/login',
        body: {'email': email.trim(), 'password': password},
      );
      final data = res['data'] as Map<String, dynamic>? ?? res;
      final token = (data['token'] ?? '').toString();
      final userJson = data['user'] as Map<String, dynamic>;
      _api.setToken(token);
      return AuthResult(
        token: token,
        user: AppUser.fromJson(userJson),
      );
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final localUser = MockSeedService.instance.authenticate(email, password);
      if (localUser == null) {
        throw const ApiException('Invalid email or password', statusCode: 401);
      }
      const token = 'offline-seeded-jwt-token';
      _api.setToken(token);
      return AuthResult(
        token: token,
        user: localUser,
        isOfflineFallback: true,
      );
    }
  }

  Future<AuthResult> loginWithGoogle({String? serverClientId}) async {
    final effectiveClientId = googleServerClientIdOverride.isNotEmpty
        ? googleServerClientIdOverride
        : (serverClientId != null && serverClientId.isNotEmpty
            ? serverClientId
            : AppConfig.googleWebClientId);

    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId:
            effectiveClientId.isNotEmpty ? effectiveClientId : null,
      );

      final account = await googleSignIn.signIn();
      if (account == null) {
        throw const ApiException('Google sign-in was cancelled');
      }

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          'Google ID token unavailable. Ensure Google OAuth Client ID is configured.',
        );
      }

      try {
        final res = await _api.post(
          '/auth/google',
          body: {'idToken': idToken, 'credential': idToken},
        );
        final data = res['data'] as Map<String, dynamic>? ?? res;
        final token = (data['token'] ?? '').toString();
        final userJson = data['user'] as Map<String, dynamic>;
        _api.setToken(token);
        return AuthResult(
          token: token,
          user: AppUser.fromJson(userJson),
        );
      } on ApiException catch (e) {
        if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
        final normalizedEmail = account.email.trim().toLowerCase();
        final matching = MockSeedService.instance.users.where(
          (u) => u.email.toLowerCase() == normalizedEmail,
        );
        final user = matching.isNotEmpty
            ? matching.first
            : AppUser(
                id: 'usr-google-${DateTime.now().millisecondsSinceEpoch}',
                name: (account.displayName?.trim().isNotEmpty ?? false)
                    ? account.displayName!.trim()
                    : account.email.split('@').first,
                email: account.email.trim(),
                role: normalizedEmail ==
                        AppConfig.seededAdminEmail.toLowerCase()
                    ? QmsRole.administration
                    : QmsRole.qcInspector,
                designation: 'Quality Inspector',
                loginAccess: 'Email + Google',
                hasLoggedIn: true,
              );
        const token = 'offline-google-jwt-token';
        _api.setToken(token);
        return AuthResult(
          token: token,
          user: user,
          isOfflineFallback: true,
        );
      }
    } on ApiException {
      rethrow;
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_failed' &&
          (e.message?.contains('10') ?? false)) {
        throw const ApiException(
          'Google Sign-In is not configured for this Android app (ApiException: 10). '
          'Register com.example.quality_management_system and your debug SHA-1 in Google Cloud Console.',
        );
      }
      throw ApiException('Google sign-in failed: ${e.message ?? e.code}');
    }
  }

  Future<AppUser> fetchMe() async {
    final res = await _api.get('/auth/me');
    final data = res['data'] as Map<String, dynamic>? ?? res;
    final userJson = data['user'] as Map<String, dynamic>? ?? data;
    return AppUser.fromJson(userJson);
  }

  Future<void> updatePassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      await _api.patch(
        '/auth/password',
        body: {'newPassword': newPassword, 'password': newPassword},
      );
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      MockSeedService.instance.setPassword(email, newPassword);
    }
  }
}

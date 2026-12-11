import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
    this.isUnauthorized = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;
  final bool isUnauthorized;

  @override
  String toString() => message;
}

/// Shared HTTP client targeting https://qualiflow-1cn0.onrender.com/api.
/// Preserves existing endpoints, payloads, and JWT Bearer contract.
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.onUnauthorized,
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String baseUrl;
  FutureOr<void> Function()? onUnauthorized;
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  String? get token => _token;

  Map<String, String> _headers() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath')
        .replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    return _send(() => _client.get(_uri(path, query), headers: _headers()));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.post(
        _uri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.patch(
        _uri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(
      () => _client.put(
        _uri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const {}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _send(() => _client.delete(_uri(path), headers: _headers()));
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(AppConfig.httpTimeout);
      final decoded = _decodeBody(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      if (response.statusCode == 401) {
        final serverMsg = _extractServerMessage(decoded);
        await onUnauthorized?.call();
        throw ApiException(
          serverMsg ?? 'Your session has expired. Please log in again.',
          statusCode: 401,
          isUnauthorized: true,
        );
      }

      throw ApiException(
        _mapHttpErrorMessage(response.statusCode, decoded),
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Unable to reach the server. Check your internet connection.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Please try again.',
        isNetworkError: true,
      );
    } on FormatException {
      throw const ApiException(
        'Received an unexpected response format from the server.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Network connection interrupted. Please try again.',
        isNetworkError: true,
      );
    }
  }

  String? _extractServerMessage(Map<String, dynamic> decoded) {
    final msg = decoded['message']?.toString().trim() ??
        decoded['error']?.toString().trim();
    if (msg != null && msg.isNotEmpty) return msg;
    return null;
  }

  String _mapHttpErrorMessage(int statusCode, Map<String, dynamic> decoded) {
    final serverMsg = _extractServerMessage(decoded);
    if (serverMsg != null) return serverMsg;
    switch (statusCode) {
      case 400:
        return 'Invalid request data. Please check your entries.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested record was not found.';
      case 409:
        return 'A conflicting record already exists.';
      default:
        if (statusCode >= 500) {
          return 'Server error ($statusCode). Please try again later.';
        }
        return 'Request failed ($statusCode).';
    }
  }

  Map<String, dynamic> _decodeBody(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return <String, dynamic>{'data': decoded};
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Authenticated HTTP client for the PantryPal Express REST API.
///
/// Override the default URL at build/run time with:
/// --dart-define=PANTRYPAL_API_URL=http://YOUR_SERVER_IP:4000
class PantryApiClient {
  PantryApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _configuredBaseUrl = String.fromEnvironment(
    'PANTRYPAL_API_URL',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.trim().isNotEmpty) {
      return _configuredBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    }
    // Android emulator reaches the host computer through 10.0.2.2.
    // Web and iOS simulator use localhost. Physical devices must use the
    // computer's LAN IP through PANTRYPAL_API_URL.
    if (kIsWeb) return 'http://localhost:4000';
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:4000'
        : 'http://localhost:4000';
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const PantryApiException(
        401,
        'Please sign in before synchronising with the server.',
      );
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const PantryApiException(
        401,
        'Could not obtain a Firebase authentication token.',
      );
    }
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final body = utf8.decode(response.bodyBytes);
    try {
      return jsonDecode(body);
    } on FormatException {
      return body;
    }
  }

  void _check(http.Response response, dynamic data) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    final message = data is Map && data['error'] is String
        ? data['error'] as String
        : 'The server returned HTTP ${response.statusCode}.';
    throw PantryApiException(response.statusCode, message);
  }

  Future<List<Map<String, dynamic>>> getPantryItems() async {
    final response = await _client
        .get(_uri('/api/pantry'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decode(response);
    _check(response, data);
    if (data is! List) {
      throw const PantryApiException(
        502,
        'The server returned an invalid pantry list.',
      );
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> createPantryItem(
    String id,
    Map<String, dynamic> item,
  ) async {
    final payload = Map<String, dynamic>.from(item)..['id'] = id;
    final response = await _client
        .post(
          _uri('/api/pantry'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response);
    _check(response, data);
    if (data is! Map) {
      throw const PantryApiException(
        502,
        'The server returned an invalid created item.',
      );
    }
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> updatePantryItem(
    String id,
    Map<String, dynamic> item,
  ) async {
    final response = await _client
        .put(
          _uri('/api/pantry/$id'),
          headers: await _headers(),
          body: jsonEncode(item),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response);
    _check(response, data);
    if (data is! Map) {
      throw const PantryApiException(
        502,
        'The server returned an invalid updated item.',
      );
    }
    return Map<String, dynamic>.from(data);
  }

  Future<void> deletePantryItem(String id) async {
    final response = await _client
        .delete(_uri('/api/pantry/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decode(response);
    _check(response, data);
  }

  void close() => _client.close();
}

class PantryApiException implements Exception {
  const PantryApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'PantryApiException($statusCode): $message';
}

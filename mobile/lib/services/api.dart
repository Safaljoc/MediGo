import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
  static const storage = FlutterSecureStorage();
  String? token;
  Future<void> init() async {
    token = await storage.read(key: 'token');
  }

  Future<void> save(String value) async {
    token = value;
    await storage.write(key: 'token', value: value);
  }

  Future<void> logout() async {
    token = null;
    await storage.delete(key: 'token');
  }

  Future<dynamic> call(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(method, Uri.parse('$base$path'));
    request.headers.addAll({
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (body != null) request.body = jsonEncode(body);
    final http.Response response;
    try {
      response = await request
          .send()
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException(
        0,
        'The server did not respond at $base. Check Docker and the API port.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Cannot reach the API at $base. Start the backend and check the port.',
      );
    }
    if (response.statusCode >= 400) {
      String? message;
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['error'] is String) {
          message = data['error'] as String;
          final details = data['details'];
          if (details is List && details.isNotEmpty && details.first is Map) {
            final first = details.first as Map;
            message = '$message. ${first['field']}: ${first['message']}';
          }
        }
      } on FormatException {
        // Some proxies and rate limit responses use plain text.
      }
      throw ApiException(
        response.statusCode,
        message ?? 'Request failed (${response.statusCode})',
      );
    }
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ApiException(
        0,
        'The server at $base did not return MediGO API data. Check the port.',
      );
    }
  }
}

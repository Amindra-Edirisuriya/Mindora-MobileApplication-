import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../config/api_config.dart';
import 'auth_service.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status});
  final String message;
  final int? status;

  @override
  String toString() => message;
}

/// Calls the Kotlin server with the login token from the Node.js backend.
///
/// Every reply is JSON shaped like `{ "success": true, ... }`.
/// Errors throw [ApiException] with the server's message.
/// A 401 (expired token) logs the user out and opens the login screen.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.kotlinBaseUrl;

  static final instance = ApiClient();

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 15);

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final token = await AuthService.getToken();
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers['Content-Type'] = 'application/json'
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(_timeout));
    } on TimeoutException {
      throw ApiException('The server took too long to reply. Please try again.');
    } catch (_) {
      throw ApiException('Cannot connect to the server. Check that the Kotlin server is running.');
    }

    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      data = <String, dynamic>{};
    }

    if (response.statusCode == 401) {
      await AppState.logout();
      throw ApiException('Your session has expired. Please log in again.', status: 401);
    }
    if (response.statusCode < 200 || response.statusCode >= 300 || data['success'] == false) {
      throw ApiException(
        data['message']?.toString() ?? 'Request failed (${response.statusCode}).',
        status: response.statusCode,
      );
    }
    return data;
  }
}

/// The phone's UTC offset, sent so the server knows when "today" starts.
String utcOffsetMinutes() => DateTime.now().timeZoneOffset.inMinutes.toString();

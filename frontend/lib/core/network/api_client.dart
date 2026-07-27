import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

/// The single HTTP door to the backend.
///
/// Every service goes through here, so JSON encoding, the bearer header,
/// timeouts and error translation are written once. A service only ever sees
/// a decoded map or an [ApiException] — never a status code or a raw body.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  String get baseUrl => _baseUrl;

  Future<Map<String, dynamic>> get(String path, {String? token}) =>
      _send(() => _client.get(_uri(path), headers: _headers(token)));

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) =>
      _send(() => _client.post(
            _uri(path),
            headers: _headers(token),
            body: jsonEncode(body),
          ));

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Map<String, String> _headers(String? token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException.offline(
        'The server took too long to respond. Please try again.',
      );
    } catch (_) {
      // Anything else at transport level — a refused connection, DNS failure,
      // no network — means we never reached the API. (Deliberately no
      // `dart:io` catch here: importing it would break the web build.)
      throw ApiException.offline(_unreachableMessage);
    }

    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      // A non-JSON body means something other than our API answered.
      throw ApiException(
        'Unexpected response from the server.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return body;

    throw ApiException(
      body['message'] as String? ?? 'Something went wrong. Please try again.',
      statusCode: response.statusCode,
      fieldErrors: _fieldErrors(body['errors']),
    );
  }

  Map<String, String> _fieldErrors(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries) entry.key.toString(): entry.value.toString(),
    };
  }

  String get _unreachableMessage {
    // In debug, say exactly which address failed — it is almost always a
    // wrong-host problem, and guessing wastes hours.
    if (kDebugMode) {
      return 'Could not reach the server at $_baseUrl.\n'
          'Start it with: npm run dev  (in the backend folder)';
    }
    return 'Could not reach the server. Check your connection and try again.';
  }

  void dispose() => _client.close();
}

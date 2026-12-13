
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class KeluargaApi {
  KeluargaApi({
    http.Client? client,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final bool _ownsClient;
  final String _baseUrl;

  String get _normalizedBaseUrl =>
      _baseUrl.replaceFirst(RegExp(r'/$'), '');

  Future<Map<String, dynamic>> createGroup({
    required String groupName,
    required String creatorName,
    String? role,
  }) async {
    final Uri uri = Uri.parse('$_normalizedBaseUrl/keluarga/groups');

    return _post(uri, {
      'groupName': groupName,
      'creatorName': creatorName,
      if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
    });
  }

  Future<Map<String, dynamic>> fetchGroup(String code) async {
    final Uri uri = Uri.parse(
      '$_normalizedBaseUrl/keluarga/groups/${Uri.encodeComponent(code)}',
    );

    final http.Response response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 10));

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> joinGroup({
    required String code,
    required String name,
    String? role,
  }) async {
    final Uri uri = Uri.parse(
      '$_normalizedBaseUrl/keluarga/groups/${Uri.encodeComponent(code)}/join',
    );

    return _post(uri, {
      'name': name,
      if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
    });
  }

  Future<Map<String, dynamic>> _post(
    Uri uri,
    Map<String, dynamic> body,
  ) async {
    final http.Response response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(body),
        )
        .timeout(const Duration(seconds: 10));

    return _decodeResponse(response);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw KeluargaApiException(
        'Server mengembalikan status HTTP ${response.statusCode}.',
      );
    }

    final dynamic decoded = json.decode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Respons keluarga bukan objek JSON.',
      );
    }

    return decoded;
  }

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class KeluargaApiException implements Exception {
  const KeluargaApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/korelasi_response.dart';

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000',
);

class KorelasiApi {
  KorelasiApi({http.Client? client, String baseUrl = apiBaseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _baseUrl = baseUrl;

  final http.Client _client;
  final bool _ownsClient;
  final String _baseUrl;

  Future<KorelasiResponse> fetchKorelasi({double? lat, double? lon}) async {
    if ((lat == null) != (lon == null)) {
      throw ArgumentError('lat and lon must be supplied together.');
    }

    final String normalizedBaseUrl = _baseUrl.replaceFirst(RegExp(r'/$'), '');
    final Map<String, String> queryParameters = <String, String>{};
    if (lat != null && lon != null) {
      queryParameters['lat'] = lat.toStringAsFixed(2);
      queryParameters['lon'] = lon.toStringAsFixed(2);
    }
    final Uri uri = Uri.parse('$normalizedBaseUrl/api/v1/korelasi').replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final http.Response response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw KorelasiApiException(
        'Server mengembalikan status HTTP ${response.statusCode}.',
      );
    }

    final dynamic decoded = json.decode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons korelasi bukan objek JSON.');
    }
    return KorelasiResponse.fromJson(decoded);
  }

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class KorelasiApiException implements Exception {
  const KorelasiApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

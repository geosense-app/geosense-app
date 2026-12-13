import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/titik_kumpul.dart';
import '../config/api_config.dart';

// Fetches assembly points from the NestJS proxy without guessing local data.
class TitikKumpulApi {
  TitikKumpulApi({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;

  Future<List<TitikKumpul>> fetch({
    required double latitude,
    required double longitude,
    required int radiusMeters,
  }) async {
    final String normalizedBaseUrl = baseUrl.replaceFirst(RegExp(r'/$'), '');
    final Uri uri = Uri.parse(
      '$normalizedBaseUrl/api/v1/panduan/titik-kumpul',
    ).replace(
      queryParameters: {
        'lat': latitude.toString(),
        'lng': longitude.toString(),
        'radius': radiusMeters.toString(),
      },
    );
    final http.Response response =
        await _client.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const TitikKumpulApiException(
        'Layanan titik kumpul tidak dapat diakses.',
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['data'] is! List<dynamic>) {
      throw const FormatException(
        'Format respons titik kumpul tidak valid.',
      );
    }

    return (decoded['data'] as List<dynamic>).map((dynamic item) {
      if (item is! Map<String, dynamic> ||
          item['id'] is! String ||
          (item['nama'] != null && item['nama'] is! String) ||
          item['lat'] is! num ||
          item['lng'] is! num) {
        throw const FormatException(
          'Format item titik kumpul tidak valid.',
        );
      }
      return TitikKumpul(
        id: item['id'] as String,
        nama: item['nama'] as String?,
        latitude: (item['lat'] as num).toDouble(),
        longitude: (item['lng'] as num).toDouble(),
      );
    }).toList();
  }

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class TitikKumpulApiException implements Exception {
  const TitikKumpulApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

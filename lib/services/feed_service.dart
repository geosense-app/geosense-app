import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:geosense_korelasi/config/api_config.dart';
import 'package:geosense_korelasi/models/feed_category.dart';
import 'package:geosense_korelasi/models/feed_item.dart';

class FeedServiceException implements Exception {
  final String message;
  const FeedServiceException(this.message);

  @override
  String toString() => message;
}

/// Memanggil GET /geohazard/feed milik backend NestJS.
class FeedService {
  FeedService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<FeedPage> fetch({
    required DateTime date,
    required FeedCategory category,
    required int page,
  }) async {
    final uri = Uri.http(ApiConfig.host, '/geohazard/feed', {
      'date': _formatDate(date),
      'category': category.apiValue,
      'page': page.toString(),
    });

    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode == 400) {
        throw const FeedServiceException('Tanggal atau kategori tidak valid.');
      }
      if (res.statusCode != 200) {
        throw FeedServiceException('Server mengembalikan status ${res.statusCode}.');
      }
      final parsed = FeedPage.tryParse(jsonDecode(res.body));
      if (parsed == null) {
        throw const FeedServiceException('Format respons tidak valid.');
      }
      return parsed;
    } on TimeoutException {
      throw const FeedServiceException('Koneksi ke server timeout.');
    } on FormatException {
      throw const FeedServiceException('Respons server tidak dapat dibaca.');
    } on http.ClientException {
      throw const FeedServiceException('Tidak dapat terhubung ke server.');
    }
  }

  /// YYYY-MM-DD dari tanggal lokal perangkat (backend membacanya sebagai tanggal WIB).
  static String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void dispose() => _client.close();
}

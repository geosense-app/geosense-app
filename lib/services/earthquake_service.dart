import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:geosense_korelasi/config/api_config.dart';
import 'package:geosense_korelasi/models/earthquake_event.dart';

/// Error yang sudah ramah ditampilkan ke pengguna.
class EarthquakeServiceException implements Exception {
  final String message;
  const EarthquakeServiceException(this.message);

  @override
  String toString() => message;
}

/// Bertanggung jawab hanya untuk memanggil API gempa & mengubahnya ke model.
class EarthquakeService {
  /// [client] bisa diganti mock saat unit test.
  EarthquakeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const int _maxPages = 20;

  /// Ambil gempa dari [daysBack] hari lalu sampai hari ini.
  Future<List<EarthquakeEvent>> fetchRecent({
    int daysBack = 15,
    String search = 'gempa',
  }) {
    final now = DateTime.now();
    return fetchByDateRange(
      start: now.subtract(Duration(days: daysBack)),
      end: now,
      search: search,
    );
  }

  /// Ambil semua halaman untuk rentang tanggal tertentu.
  Future<List<EarthquakeEvent>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String search = 'gempa',
  }) async {
    final events = <EarthquakeEvent>[];
    int page = 1;
    int lastPage = 1;

    do {
      final body = await _getPage(
        start: start,
        end: end,
        search: search,
        page: page,
      );

      final data = (body['data'] as List?) ?? const [];
      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;
        final event = EarthquakeEvent.tryParse(item);
        if (event != null) events.add(event);
      }

      final meta = body['meta'];
      lastPage = meta is Map ? (meta['last_page'] as num?)?.toInt() ?? page : page;
      page++;
    } while (page <= lastPage && page <= _maxPages);

    return events;
  }

  Future<Map<String, dynamic>> _getPage({
    required DateTime start,
    required DateTime end,
    required String search,
    required int page,
  }) async {
    final uri = Uri.http(ApiConfig.host, '/geohazard/earthquake/filter', {
      'start_date': '2026-01-02',
      'end_date': _formatDate(end),
      'search': search,
      'page': page.toString(),
    });

    try {
      final response = await _client.get(uri).timeout(ApiConfig.timeout);

      if (response.statusCode != 200) {
        throw EarthquakeServiceException(
          'Server mengembalikan status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const EarthquakeServiceException('Format respons tidak valid.');
      }
      return decoded;
    } on TimeoutException {
      throw const EarthquakeServiceException('Koneksi ke server timeout.');
    } on FormatException {
      throw const EarthquakeServiceException('Respons server tidak dapat dibaca.');
    } on http.ClientException {
      throw const EarthquakeServiceException('Tidak dapat terhubung ke server.');
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void dispose() => _client.close();
}

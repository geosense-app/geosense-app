import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geosense_korelasi/config/api_config.dart';
import 'package:geosense_korelasi/models/geohazard_models.dart';
import 'package:geosense_korelasi/services/offline_snapshot_store.dart';

class GeohazardException implements Exception {
  final String message;
  const GeohazardException(this.message);

  @override
  String toString() => message;
}

/// Memanggil GET /geohazard/nearby?lat=..&lng=.. milik backend NestJS.
///
/// Aplikasi TIDAK pernah menyentuh MAGMA / Secret Key; semuanya lewat backend
/// (yang melakukan login, menyimpan token, dan cache). Di sisi klien tetap ada
/// pengaman: tidak ada dua request berdekatan kurang dari 3 detik.
class GeohazardService {
  GeohazardService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration minInterval = Duration(seconds: 3);

  DateTime? _lastCall;
  LatLng? _lastPos;
  GeohazardSnapshot? _lastSnapshot;

  Future<GeohazardSnapshot> fetchNearby(LatLng pos) async {
    final last = _lastCall;
    final cached = _lastSnapshot;
    if (last != null &&
        cached != null &&
        _lastPos == pos &&
        DateTime.now().difference(last) < minInterval) {
      return cached; // dilarang polling < 3 detik: pakai cache
    }
    _lastCall = DateTime.now();

    final uri = Uri.http(ApiConfig.host, '/geohazard/nearby', {
      'lat': pos.latitude.toStringAsFixed(6),
      'lng': pos.longitude.toStringAsFixed(6),
    });

    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode == 400) {
        throw const GeohazardException('Koordinat lokasi tidak valid.');
      }
      if (res.statusCode != 200) {
        throw GeohazardException('Server mengembalikan status ${res.statusCode}.');
      }
      final decoded = jsonDecode(res.body);
      final snap = GeohazardSnapshot.tryParse(decoded);
      if (snap == null) {
        throw const GeohazardException('Format respons tidak valid.');
      }
      if (decoded is Map) {
        // Persist only after successful parsing; a failed response never erases good data.
        await OfflineSnapshotStore.instance.save(Map<String, dynamic>.from(decoded));
      }
      _lastPos = pos;
      _lastSnapshot = snap;
      return snap;
    } on TimeoutException {
      throw const GeohazardException('Koneksi ke server timeout.');
    } on FormatException {
      throw const GeohazardException('Respons server tidak dapat dibaca.');
    } on http.ClientException {
      throw const GeohazardException('Tidak dapat terhubung ke server.');
    }
  }

  /// Memulihkan snapshot terakhir yang tersimpan di perangkat (tanpa request jaringan).
  static Future<GeohazardSnapshot?> loadOfflineSnapshot() async {
    final raw = await OfflineSnapshotStore.instance.load();
    return GeohazardSnapshot.tryParse(raw);
  }

  void dispose() => _client.close();
}

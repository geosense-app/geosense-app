import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationUnavailable implements Exception {
  final String message;
  const LocationUnavailable(this.message);

  @override
  String toString() => message;
}

/// Satu pintu untuk posisi pengguna (dipakai peta, monitor, dan service background).
/// Permintaan bersamaan digabung, hasil di-cache singkat agar GPS tidak dipanggil berulang.
class LocationProvider {
  LocationProvider._();
  static final LocationProvider instance = LocationProvider._();

  static const _kLat = 'last_lat';
  static const _kLng = 'last_lng';
  static const Duration _freshFor = Duration(seconds: 45);

  LatLng? _cached;
  DateTime? _cachedAt;
  Future<LatLng>? _inflight;

  /// [interactive] false = dipanggil dari service background (tidak boleh meminta izin).
  Future<LatLng> current({bool force = false, bool interactive = true}) {
    final at = _cachedAt;
    if (!force &&
        _cached != null &&
        at != null &&
        DateTime.now().difference(at) < _freshFor) {
      return Future.value(_cached!);
    }
    return _inflight ??= _resolve(interactive).whenComplete(() => _inflight = null);
  }

  Future<LatLng> _resolve(bool interactive) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationUnavailable('GPS belum diaktifkan.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && interactive) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const LocationUnavailable('Izin lokasi ditolak.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationUnavailable(
          'Izin lokasi ditolak permanen. Silakan aktifkan melalui pengaturan aplikasi.',
        );
      }

      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return await _remember(LatLng(p.latitude, p.longitude));
    } catch (e) {
      // Di background, lebih baik pakai posisi terakhir daripada tidak memantau sama sekali.
      if (!interactive) {
        final fallback = await _lastKnown();
        if (fallback != null) return fallback;
      }
      if (e is LocationUnavailable) rethrow;
      throw const LocationUnavailable('Lokasi tidak dapat diambil.');
    }
  }

  Future<LatLng> _remember(LatLng p) async {
    _cached = p;
    _cachedAt = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kLat, p.latitude);
      await prefs.setDouble(_kLng, p.longitude);
    } catch (_) {}
    return p;
  }

  /// Posisi terakhir tersimpan; aman dipakai ketika GPS atau jaringan tidak tersedia.
  Future<LatLng?> lastKnown() => _lastKnown();

  Future<LatLng?> _lastKnown() async {
    try {
      if (!kIsWeb) {
        final p = await Geolocator.getLastKnownPosition();
        if (p != null) return LatLng(p.latitude, p.longitude);
      }
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final lat = prefs.getDouble(_kLat);
      final lng = prefs.getDouble(_kLng);
      if (lat != null && lng != null) return LatLng(lat, lng);
    } catch (_) {}
    return null;
  }
}

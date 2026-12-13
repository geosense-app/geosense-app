import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Konfigurasi dasar API. Semua alamat backend dibaca dari file `.env`
/// di root proyek (didaftarkan sebagai asset di pubspec.yaml):
///
///   API_BASE_URL=http://192.168.1.10:3000
///   API_BASE_URL_ANDROID=http://10.0.2.2:3000   # opsional, khusus Android
///
/// Bila `.env` tidak ada / kuncinya kosong, dipakai nilai bawaan untuk
/// pengembangan lokal (localhost, atau 10.0.2.2 di emulator Android).
class ApiConfig {
  const ApiConfig._();

  static const String envFile = '.env';
  static const String _baseKey = 'API_BASE_URL';
  static const String _androidKey = 'API_BASE_URL_ANDROID';

  /// Muat `.env` (aman dipanggil berkali-kali). Panggil di main() dan di awal
  /// isolate lain (mis. service background), karena tiap isolate punya
  /// salinan dotenv sendiri.
  static Future<void> ensureLoaded() async {
    if (dotenv.isInitialized) return;
    try {
      await dotenv.load(fileName: envFile);
    } catch (e) {
      debugPrint('ApiConfig: .env tidak dapat dimuat, memakai nilai bawaan ($e)');
    }
  }

  static String? _read(String key) {
    if (!dotenv.isInitialized) return null;
    final v = dotenv.env[key]?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// URL dasar backend tanpa garis miring di akhir, mis. `http://localhost:3000`.
  static String get baseUrl {
    final value = (_isAndroid ? _read(_androidKey) : null) ??
        _read(_baseKey) ??
        (_isAndroid ? 'http://10.0.2.2:3000' : 'http://localhost:3000');
    return value.replaceFirst(RegExp(r'/+$'), '');
  }

  /// Membangun URI lengkap ke backend: `ApiConfig.uri('/geohazard/feed', {...})`.
  static Uri uri(String path, [Map<String, dynamic>? queryParameters]) {
    final base = Uri.parse(baseUrl);
    final basePath = base.path.replaceFirst(RegExp(r'/+$'), '');
    final suffix = path.startsWith('/') ? path : '/$path';
    return base.replace(
      path: '$basePath$suffix',
      queryParameters: (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters,
    );
  }

  static const Duration timeout = Duration(seconds: 20);
}

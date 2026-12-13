import 'package:flutter/foundation.dart';

/// Konfigurasi dasar API. Ubah di satu tempat ini saja.
class ApiConfig {
  const ApiConfig._();

  /// Bisa di-override saat build:
  /// flutter run --dart-define=API_HOST=192.168.1.10:3000
  static const String _hostOverride =
      String.fromEnvironment('API_HOST', defaultValue: '');

  /// Android emulator mengakses localhost komputer lewat 10.0.2.2.
  static String get host {
    if (_hostOverride.isNotEmpty) return _hostOverride;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2:3000';
    }
    return 'localhost:3000';
  }

  static const Duration timeout = Duration(seconds: 20);
}

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mode offline aplikasi (bukan mematikan Wi-Fi/data seluler perangkat).
/// Data bahaya terakhir tetap tersimpan di memori; request jaringan dihentikan.
class OfflineMode extends ChangeNotifier {
  OfflineMode._();
  static final OfflineMode instance = OfflineMode._();

  static const _key = 'geosense_offline_mode';
  bool _isOffline = false;
  bool _initialized = false;

  bool get isOffline => _isOffline;

  Future<void> initialize() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    _isOffline = prefs.getBool(_key) ?? false;
    _initialized = true;
  }

  Future<void> setOffline(bool value) async {
    if (_isOffline == value) return;
    _isOffline = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}

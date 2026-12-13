import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan respons backend terakhir yang valid agar dapat dipulihkan tanpa internet.
/// Data disimpan apa adanya supaya parser model tetap menjadi satu-satunya sumber format.
class OfflineSnapshotStore {
  OfflineSnapshotStore._();
  static final OfflineSnapshotStore instance = OfflineSnapshotStore._();

  static const _dataKey = 'geosense_last_valid_geohazard_snapshot_v1';
  static const _savedAtKey = 'geosense_last_valid_geohazard_snapshot_saved_at_v1';

  Future<void> save(Map<String, dynamic> response) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dataKey, jsonEncode(response));
    await prefs.setInt(_savedAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dataKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Snapshot rusak tidak boleh menimpa atau mematikan aplikasi.
    }
    return null;
  }

  Future<DateTime?> savedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_savedAtKey);
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }
}

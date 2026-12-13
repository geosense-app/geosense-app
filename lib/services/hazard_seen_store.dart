import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Mengingat `dedupe_key` kejadian yang sudah ditampilkan/dinotifikasikan, dipakai bersama
/// oleh isolate UI dan isolate service background agar satu kejadian tidak diumumkan dua kali.
/// Kunci gunung api berformat "KODE:STATUS" sehingga kenaikan status memicu peringatan baru.
class HazardSeenStore {
  HazardSeenStore._();

  static const _key = 'hazard_seen_v1';
  static const Duration _ttl = Duration(hours: 48);

  static Future<Map<String, int>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // isolate lain mungkin sudah menulis
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  /// Subset [keys] yang belum pernah ditandai.
  static Future<Set<String>> filterNew(Iterable<String> keys) async {
    final seen = await _load();
    return keys.where((k) => !seen.containsKey(k)).toSet();
  }

  static Future<void> markSeen(Iterable<String> keys) async {
    final seen = await _load();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final k in keys) {
      seen[k] = now;
    }
    final cutoff = now - _ttl.inMilliseconds;
    seen.removeWhere((_, t) => t < cutoff);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(seen));
  }

  static const _kNotifiedAt = 'hazard_last_notified_at';

  /// Dicatat service background tiap kali menampilkan notifikasi peringatan.
  static Future<void> markNotifiedNow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kNotifiedAt, DateTime.now().millisecondsSinceEpoch);
  }

  /// Waktu (epoch ms) notifikasi peringatan terakhir dari service background.
  static Future<int?> lastNotifiedAt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getInt(_kNotifiedAt);
  }
}

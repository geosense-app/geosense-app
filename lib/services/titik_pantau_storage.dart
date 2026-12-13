import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/titik_pantau.dart';

class TitikPantauStorage {
  TitikPantauStorage({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'keluarga_titik_pantau_v1';
  static const int maxWatchpoints = 5;

  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<List<TitikPantau>> load() async {
    final SharedPreferences prefs = await _preferencesProvider();
    final String? rawJson = prefs.getString(storageKey);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return <TitikPantau>[];
    }

    try {
      final dynamic decoded = jsonDecode(rawJson);
      if (decoded is! List<dynamic>) {
        throw const TitikPantauStorageException(
          'Format data titik pantau lokal tidak valid.',
        );
      }

      final List<TitikPantau> items = <TitikPantau>[];
      for (final dynamic entry in decoded) {
        final TitikPantau? parsed = TitikPantau.tryFromJson(entry);
        if (parsed != null) {
          items.add(parsed);
          if (items.length >= maxWatchpoints) {
            break;
          }
        }
      }
      return items;
    } on FormatException {
      throw const TitikPantauStorageException(
        'Data titik pantau lokal rusak dan tidak dapat dibaca.',
      );
    }
  }

  Future<void> saveAll(List<TitikPantau> items) async {
    if (items.length > maxWatchpoints) {
      throw const TitikPantauStorageException(
        'Maksimal $maxWatchpoints titik pantau dapat disimpan.',
      );
    }
    final SharedPreferences prefs = await _preferencesProvider();
    final String encoded = jsonEncode(
      items.map((TitikPantau item) => item.toJson()).toList(),
    );
    final bool saved = await prefs.setString(storageKey, encoded);
    if (!saved) {
      throw const TitikPantauStorageException(
        'Gagal menyimpan titik pantau ke penyimpanan lokal.',
      );
    }
  }
}

class TitikPantauStorageException implements Exception {
  const TitikPantauStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

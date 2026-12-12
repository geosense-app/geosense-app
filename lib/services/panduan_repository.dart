import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/panduan.dart';

// Loads the bundled guide and rejects data that does not match its schema.
class PanduanRepository {
  PanduanRepository({Future<String> Function()? loadAsset})
      : _loadAsset =
            loadAsset ?? (() => rootBundle.loadString('assets/panduan.json'));

  final Future<String> Function() _loadAsset;

  Future<List<PanduanSkenario>> load() async {
    final String contents;
    try {
      contents = await _loadAsset();
    } catch (_) {
      throw const PanduanDataException(
        'assets/panduan.json tidak dapat dibaca.',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(contents);
    } on FormatException {
      throw const PanduanDataException(
        'Format assets/panduan.json rusak. Periksa sintaks JSON-nya.',
      );
    }

    try {
      return _parseScenarios(decoded);
    } on PanduanDataException {
      rethrow;
    } on TypeError {
      throw const PanduanDataException(
        'Skema assets/panduan.json tidak valid. Periksa tipe setiap field.',
      );
    }
  }

  List<PanduanSkenario> _parseScenarios(dynamic decoded) {
    if (decoded is! Map<String, dynamic> ||
        decoded.keys.toSet().difference({'\$comment', 'skenario'}).isNotEmpty ||
        decoded['skenario'] is! List<dynamic>) {
      throw const PanduanDataException(
        'Skema assets/panduan.json harus berisi daftar skenario.',
      );
    }

    final List<dynamic> entries = decoded['skenario'] as List<dynamic>;
    if (entries.length != 4) {
      throw const PanduanDataException(
        'Skema assets/panduan.json harus memuat tepat empat skenario.',
      );
    }

    final Set<String> ids = {};
    return entries.indexed.map((entry) {
      final int index = entry.$1;
      final dynamic item = entry.$2;
      final String path = 'skenario[$index]';
      final Map<String, dynamic> scenario = _requireObject(item, path);
      _requireKeys(
        scenario,
        {
          'id',
          'judul',
          'badge',
          'langkah',
          'sumber',
          'terakhirDitinjau',
        },
        path,
      );

      final String id = _requireString(scenario, 'id', path);
      if (!ids.add(id)) {
        throw PanduanDataException('$path.id harus unik.');
      }

      final dynamic rawSteps = scenario['langkah'];
      if (rawSteps is! List<dynamic> || rawSteps.isEmpty) {
        throw PanduanDataException('$path.langkah harus berupa daftar langkah.');
      }

      final List<LangkahPanduan> steps =
          rawSteps.indexed.map((stepEntry) {
        final int stepIndex = stepEntry.$1;
        final Map<String, dynamic> step =
            _requireObject(stepEntry.$2, '$path.langkah[$stepIndex]');
        _requireKeys(step, {'urutan', 'judul', 'teks'}, '$path.langkah[$stepIndex]');
        final dynamic order = step['urutan'];
        if (order is! int || order != stepIndex + 1) {
          throw PanduanDataException(
            '$path.langkah[$stepIndex].urutan harus berurutan mulai dari 1.',
          );
        }
        return LangkahPanduan(
          urutan: order,
          judul: _requireString(step, 'judul', '$path.langkah[$stepIndex]'),
          teks: _requireString(step, 'teks', '$path.langkah[$stepIndex]'),
        );
      }).toList();

      final Map<String, dynamic> rawSource =
          _requireObject(scenario['sumber'], '$path.sumber');
      _requireKeys(
        rawSource,
        {'nama', 'url', 'tanggalAkses'},
        '$path.sumber',
      );
      final String sourceUrl = _requireString(
        rawSource,
        'url',
        '$path.sumber',
        allowEmpty: true,
      );
      if (sourceUrl.isNotEmpty) {
        final Uri? uri = Uri.tryParse(sourceUrl);
        if (uri == null ||
            (uri.scheme != 'http' && uri.scheme != 'https') ||
            uri.host.isEmpty) {
          throw PanduanDataException('$path.sumber.url harus berupa URL HTTP(S).');
        }
      }

      return PanduanSkenario(
        id: id,
        judul: _requireString(scenario, 'judul', path),
        badge: _requireString(scenario, 'badge', path),
        langkah: steps,
        sumber: SumberPanduan(
          nama: _requireString(rawSource, 'nama', '$path.sumber'),
          url: sourceUrl,
          tanggalAkses:
              _requireString(rawSource, 'tanggalAkses', '$path.sumber'),
        ),
        terakhirDitinjau:
            _requireString(scenario, 'terakhirDitinjau', path),
      );
    }).toList();
  }

  Map<String, dynamic> _requireObject(dynamic value, String path) {
    if (value is! Map<String, dynamic>) {
      throw PanduanDataException('$path harus berupa objek JSON.');
    }
    return value;
  }

  String _requireString(
    Map<String, dynamic> value,
    String key,
    String path, {
    bool allowEmpty = false,
  }) {
    final dynamic item = value[key];
    if (item is! String || (!allowEmpty && item.trim().isEmpty)) {
      throw PanduanDataException('$path.$key harus berupa teks.');
    }
    return item;
  }

  void _requireKeys(
    Map<String, dynamic> object,
    Set<String> requiredKeys,
    String path,
  ) {
    if (object.keys.toSet().difference(requiredKeys).isNotEmpty ||
        requiredKeys.difference(object.keys.toSet()).isNotEmpty) {
      throw PanduanDataException('$path memiliki field yang hilang atau asing.');
    }
  }
}

class PanduanDataException implements Exception {
  const PanduanDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

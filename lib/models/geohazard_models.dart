import 'package:latlong2/latlong.dart';

/// Jenis bencana yang dikirim endpoint GET /geohazard/nearby.
enum HazardType { gempa, gunungApi, gerakanTanah }

/// Prioritas notifikasi dari backend (bukan status resmi PVMBG).
enum HazardLevel { rendah, sedang, tinggi }

HazardLevel _parseLevel(Object? v) {
  switch (v) {
    case 'tinggi':
      return HazardLevel.tinggi;
    case 'sedang':
      return HazardLevel.sedang;
    default:
      return HazardLevel.rendah;
  }
}

double? _num(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

String _str(Object? v) => v == null ? '' : v.toString();

String? _strOrNull(Object? v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

LatLng? _point(Object? lat, Object? lng) {
  final la = _num(lat);
  final lo = _num(lng);
  if (la == null || lo == null) return null;
  if (la < -90 || la > 90 || lo < -180 || lo > 180) return null;
  return LatLng(la, lo);
}

class HazardNotificationInfo {
  final HazardLevel level;
  final String title;
  final String body;

  const HazardNotificationInfo({
    required this.level,
    required this.title,
    required this.body,
  });

  factory HazardNotificationInfo.fromJson(Object? json) {
    final j = _map(json);
    return HazardNotificationInfo(
      level: _parseLevel(j['level']),
      title: _str(j['title']),
      body: _str(j['body']),
    );
  }
}

class NearbyEarthquake {
  final String id;
  final String dedupeKey;
  final String judul;
  final double magnitude;
  final double kedalaman;
  final LatLng point;
  final String lokasi;
  final String kotaTerdekat;
  final String localDatetime;
  final String timeZone;
  final String? intensitas;
  final bool berpotensiTsunami;
  final double distanceKm;
  final int ageMinutes;
  final HazardNotificationInfo notification;

  const NearbyEarthquake({
    required this.id,
    required this.dedupeKey,
    required this.judul,
    required this.magnitude,
    required this.kedalaman,
    required this.point,
    required this.lokasi,
    required this.kotaTerdekat,
    required this.localDatetime,
    required this.timeZone,
    required this.intensitas,
    required this.berpotensiTsunami,
    required this.distanceKm,
    required this.ageMinutes,
    required this.notification,
  });

  static NearbyEarthquake? tryParse(Object? json) {
    final j = _map(json);
    final p = _point(j['latitude'], j['longitude']);
    if (p == null) return null;
    final id = _str(j['id']);
    return NearbyEarthquake(
      id: id,
      dedupeKey: _strOrNull(j['dedupe_key']) ?? id,
      judul: _str(j['judul']),
      magnitude: _num(j['magnitude']) ?? 0,
      kedalaman: _num(j['kedalaman']) ?? 0,
      point: p,
      lokasi: _str(j['lokasi']),
      kotaTerdekat: _str(j['kota_terdekat']),
      localDatetime: _str(j['local_datetime']),
      timeZone: _str(j['time_zone']),
      intensitas: _strOrNull(j['intensitas']),
      berpotensiTsunami: j['berpotensi_tsunami'] == true,
      distanceKm: _num(j['distance_km']) ?? 0,
      ageMinutes: (_num(j['age_minutes']) ?? 0).round(),
      notification: HazardNotificationInfo.fromJson(j['notification']),
    );
  }
}

class NearbyGroundMovement {
  final String id;
  final String dedupeKey;
  final String judul;
  final LatLng point;
  final String provinsi;
  final String kabupatenKota;
  final String kecamatan;
  final String kelurahan;
  final String localDatetime;
  final String timeZone;
  final String deskripsi;
  final String? rekomendasi;
  final double distanceKm;
  final int ageMinutes;
  final HazardNotificationInfo notification;

  const NearbyGroundMovement({
    required this.id,
    required this.dedupeKey,
    required this.judul,
    required this.point,
    required this.provinsi,
    required this.kabupatenKota,
    required this.kecamatan,
    required this.kelurahan,
    required this.localDatetime,
    required this.timeZone,
    required this.deskripsi,
    required this.rekomendasi,
    required this.distanceKm,
    required this.ageMinutes,
    required this.notification,
  });

  static NearbyGroundMovement? tryParse(Object? json) {
    final j = _map(json);
    final p = _point(j['latitude'], j['longitude']);
    if (p == null) return null;
    final id = _str(j['id']);
    return NearbyGroundMovement(
      id: id,
      dedupeKey: _strOrNull(j['dedupe_key']) ?? id,
      judul: _str(j['judul']),
      point: p,
      provinsi: _str(j['provinsi']),
      kabupatenKota: _str(j['kabupaten_kota']),
      kecamatan: _str(j['kecamatan']),
      kelurahan: _str(j['kelurahan']),
      localDatetime: _str(j['local_datetime']),
      timeZone: _str(j['time_zone']),
      deskripsi: _str(j['deskripsi']),
      rekomendasi: _strOrNull(j['rekomendasi']),
      distanceKm: _num(j['distance_km']) ?? 0,
      ageMinutes: (_num(j['age_minutes']) ?? 0).round(),
      notification: HazardNotificationInfo.fromJson(j['notification']),
    );
  }
}

class NearbyVolcano {
  final String id;
  final String dedupeKey;
  final String nama;

  /// Status resmi MAGMA: 1 Normal, 2 Waspada, 3 Siaga, 4 Awas.
  final int status;
  final String statusLabel;
  final LatLng point;
  final double elevation;
  final String tanggalLaporan;
  final String rekomendasi;
  final double distanceKm;
  final HazardNotificationInfo notification;

  const NearbyVolcano({
    required this.id,
    required this.dedupeKey,
    required this.nama,
    required this.status,
    required this.statusLabel,
    required this.point,
    required this.elevation,
    required this.tanggalLaporan,
    required this.rekomendasi,
    required this.distanceKm,
    required this.notification,
  });

  static NearbyVolcano? tryParse(Object? json) {
    final j = _map(json);
    final p = _point(j['latitude'], j['longitude']);
    if (p == null) return null;
    final id = _str(j['id']);
    final status = (_num(j['status']) ?? 0).round();
    return NearbyVolcano(
      id: id,
      dedupeKey: _strOrNull(j['dedupe_key']) ?? '$id:$status',
      nama: _str(j['nama']),
      status: status,
      statusLabel: _str(j['status_label']),
      point: p,
      elevation: _num(j['elevation']) ?? 0,
      tanggalLaporan: _str(j['tanggal_laporan']),
      rekomendasi: _str(j['rekomendasi']),
      distanceKm: _num(j['distance_km']) ?? 0,
      notification: HazardNotificationInfo.fromJson(j['notification']),
    );
  }
}

/// Parameter pencarian yang dipakai backend (dibaca dari field `query`).
class SnapshotQuery {
  final double quakeRadiusKm;
  final double quakeMaxAgeHours;
  final double groundMovementRadiusKm;
  final double groundMovementMaxAgeHours;
  final double volcanoRadiusKm;
  final int volcanoMinStatus;

  const SnapshotQuery({
    this.quakeRadiusKm = 300,
    this.quakeMaxAgeHours = 6,
    this.groundMovementRadiusKm = 50,
    this.groundMovementMaxAgeHours = 72,
    this.volcanoRadiusKm = 100,
    this.volcanoMinStatus = 2,
  });

  factory SnapshotQuery.fromJson(Object? json) {
    final j = _map(json);
    final q = _map(j['quake']);
    final g = _map(j['groundMovement']);
    final v = _map(j['volcano']);
    return SnapshotQuery(
      quakeRadiusKm: _num(q['radiusKm']) ?? 300,
      quakeMaxAgeHours: _num(q['maxAgeHours']) ?? 6,
      groundMovementRadiusKm: _num(g['radiusKm']) ?? 50,
      groundMovementMaxAgeHours: _num(g['maxAgeHours']) ?? 72,
      volcanoRadiusKm: _num(v['radiusKm']) ?? 100,
      volcanoMinStatus: (_num(v['minStatus']) ?? 2).round(),
    );
  }
}

/// Satu kejadian untuk keperluan notifikasi (dedupe berdasarkan [key]).
class HazardEvent {
  final String key;
  final HazardType type;
  final HazardLevel level;
  final String title;
  final String body;
  final bool tsunami;

  const HazardEvent({
    required this.key,
    required this.type,
    required this.level,
    required this.title,
    required this.body,
    this.tsunami = false,
  });
}

/// Hasil GET /geohazard/nearby.
class GeohazardSnapshot {
  final DateTime generatedAt;
  final SnapshotQuery query;

  /// Sumber yang gagal dimuat backend. Daftarnya kosong, TETAPI itu bukan berarti aman.
  final List<String> unavailable;
  final List<NearbyEarthquake> gempa;
  final List<NearbyGroundMovement> gerakanTanah;
  final List<NearbyVolcano> gunungApi;

  const GeohazardSnapshot({
    required this.generatedAt,
    required this.query,
    required this.unavailable,
    required this.gempa,
    required this.gerakanTanah,
    required this.gunungApi,
  });

  static GeohazardSnapshot? tryParse(Object? body) {
    if (body is! Map) return null;
    final j = Map<String, dynamic>.from(body);

    List<T> list<T>(Object? raw, T? Function(Object?) parse) {
      final out = <T>[];
      if (raw is List) {
        for (final item in raw) {
          final parsed = parse(item);
          if (parsed != null) out.add(parsed);
        }
      }
      return out;
    }

    final gunung = list<NearbyVolcano>(j['gunung_api'], NearbyVolcano.tryParse)
      ..sort((a, b) {
        final byStatus = b.status.compareTo(a.status);
        return byStatus != 0 ? byStatus : a.distanceKm.compareTo(b.distanceKm);
      });

    return GeohazardSnapshot(
      generatedAt:
          DateTime.tryParse(_str(j['generated_at']))?.toLocal() ?? DateTime.now(),
      query: SnapshotQuery.fromJson(j['query']),
      unavailable: [
        if (j['unavailable'] is List)
          for (final u in j['unavailable'] as List) u.toString(),
      ],
      gempa: list<NearbyEarthquake>(j['gempa_bumi'], NearbyEarthquake.tryParse)
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm)),
      gerakanTanah: list<NearbyGroundMovement>(
          j['gerakan_tanah'], NearbyGroundMovement.tryParse)
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm)),
      gunungApi: gunung,
    );
  }

  bool get hasAlert =>
      gempa.isNotEmpty || gerakanTanah.isNotEmpty || gunungApi.isNotEmpty;

  /// Ada gempa yang berpotensi tsunami.
  bool get tsunami => gempa.any((q) => q.berpotensiTsunami);

  /// Gempa prioritas: yang berpotensi tsunami dulu, lalu yang terdekat.
  NearbyEarthquake? get primaryQuake {
    for (final q in gempa) {
      if (q.berpotensiTsunami) return q;
    }
    return gempa.isEmpty ? null : gempa.first;
  }

  NearbyVolcano? get primaryVolcano => gunungApi.isEmpty ? null : gunungApi.first;

  NearbyGroundMovement? get primaryGroundMovement =>
      gerakanTanah.isEmpty ? null : gerakanTanah.first;

  GeohazardSnapshot copyWith({
    List<NearbyEarthquake>? gempa,
    List<NearbyGroundMovement>? gerakanTanah,
    List<NearbyVolcano>? gunungApi,
  }) =>
      GeohazardSnapshot(
        generatedAt: generatedAt,
        query: query,
        unavailable: unavailable,
        gempa: gempa ?? this.gempa,
        gerakanTanah: gerakanTanah ?? this.gerakanTanah,
        gunungApi: gunungApi ?? this.gunungApi,
      );

  /// Semua kejadian aktif, dipakai untuk deteksi kejadian baru & notifikasi.
  List<HazardEvent> get events => [
        for (final q in gempa)
          HazardEvent(
            key: q.dedupeKey,
            type: HazardType.gempa,
            level: q.berpotensiTsunami ? HazardLevel.tinggi : q.notification.level,
            title: q.berpotensiTsunami
                ? 'PERINGATAN TSUNAMI: ${q.notification.title}'
                : q.notification.title,
            body: q.notification.body,
            tsunami: q.berpotensiTsunami,
          ),
        for (final v in gunungApi)
          HazardEvent(
            key: v.dedupeKey,
            type: HazardType.gunungApi,
            level: v.notification.level,
            title: v.notification.title,
            body: v.notification.body,
          ),
        for (final g in gerakanTanah)
          HazardEvent(
            key: g.dedupeKey,
            type: HazardType.gerakanTanah,
            level: g.notification.level,
            title: g.notification.title,
            body: g.notification.body,
          ),
      ];
}

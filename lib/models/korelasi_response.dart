class GempaKorelasi {
  const GempaKorelasi({
    required this.id,
    required this.judul,
    required this.magnitude,
    required this.kedalaman,
    required this.localDateTime,
    required this.timeZone,
    required this.lokasi,
    required this.kotaTerdekat,
    required this.latitude,
    required this.longitude,
    required this.berpotensiTsunami,
    required this.intensitas,
    required this.deskripsiTeks,
    required this.rekomendasiTeks,
    required this.sumberUrl,
  });

  final String id;
  final String judul;
  final num magnitude;
  final num kedalaman;
  final String localDateTime;
  final String timeZone;
  final String lokasi;
  final String kotaTerdekat;
  final num latitude;
  final num longitude;
  final bool berpotensiTsunami;
  final Object? intensitas;
  final String deskripsiTeks;
  final String rekomendasiTeks;
  final String sumberUrl;

  factory GempaKorelasi.fromJson(Map<String, dynamic> json) {
    return GempaKorelasi(
      id: json['id'] as String,
      judul: json['judul'] as String,
      magnitude: json['magnitude'] as num,
      kedalaman: json['kedalaman'] as num,
      localDateTime: json['local_datetime'] as String,
      timeZone: json['time_zone'] as String,
      lokasi: json['lokasi'] as String,
      kotaTerdekat: json['kota_terdekat'] as String,
      latitude: json['latitude'] as num,
      longitude: json['longitude'] as num,
      berpotensiTsunami: json['berpotensi_tsunami'] as bool,
      intensitas: json['intensitas'],
      deskripsiTeks: json['deskripsi_teks'] as String,
      rekomendasiTeks: json['rekomendasi_teks'] as String,
      sumberUrl: json['sumber_url'] as String,
    );
  }
}

class MetadataKorelasi {
  const MetadataKorelasi({
    required this.sumber,
    required this.fetchedAt,
    required this.stale,
    required this.disclaimer,
  });

  final String sumber;
  final String fetchedAt;
  final bool stale;
  final String disclaimer;

  MetadataKorelasi copyWith({bool? stale}) {
    return MetadataKorelasi(
      sumber: sumber,
      fetchedAt: fetchedAt,
      stale: stale ?? this.stale,
      disclaimer: disclaimer,
    );
  }

  factory MetadataKorelasi.fromJson(Map<String, dynamic> json) {
    return MetadataKorelasi(
      sumber: json['sumber'] as String,
      fetchedAt: json['fetched_at'] as String,
      stale: json['stale'] as bool,
      disclaimer: json['disclaimer'] as String,
    );
  }
}

class CurahHujanKorelasi {
  const CurahHujanKorelasi({
    required this.nilai,
    required this.unit,
    required this.waktu,
    required this.intervalDetik,
    required this.sumber,
    required this.sumberUrl,
    required this.latitude,
    required this.longitude,
    required this.keterangan,
  });

  final num? nilai;
  final String? unit;
  final String? waktu;
  final num? intervalDetik;
  final String sumber;
  final String sumberUrl;
  final num? latitude;
  final num? longitude;
  final String? keterangan;

  factory CurahHujanKorelasi.fromJson(Map<String, dynamic> json) {
    return CurahHujanKorelasi(
      nilai: json['nilai'] as num?,
      unit: json['unit'] as String?,
      waktu: json['waktu'] as String?,
      intervalDetik: json['interval_detik'] as num?,
      sumber: json['sumber'] as String,
      sumberUrl: json['sumber_url'] as String,
      latitude: json['latitude'] as num?,
      longitude: json['longitude'] as num?,
      keterangan: json['keterangan'] as String?,
    );
  }
}

class KorelasiResponse {
  const KorelasiResponse({
    required this.data,
    required this.metadata,
    required this.curahHujan,
  });

  final GempaKorelasi data;
  final MetadataKorelasi metadata;
  final CurahHujanKorelasi curahHujan;

  KorelasiResponse withStale() {
    return KorelasiResponse(
      data: data,
      metadata: metadata.copyWith(stale: true),
      curahHujan: curahHujan,
    );
  }

  factory KorelasiResponse.fromJson(Map<String, dynamic> json) {
    return KorelasiResponse(
      data: GempaKorelasi.fromJson(json['data'] as Map<String, dynamic>),
      metadata: MetadataKorelasi.fromJson(
        json['metadata'] as Map<String, dynamic>,
      ),
      curahHujan: CurahHujanKorelasi.fromJson(
        json['curah_hujan'] as Map<String, dynamic>,
      ),
    );
  }
}

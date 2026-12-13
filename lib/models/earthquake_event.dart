import 'package:latlong2/latlong.dart';

/// Model kejadian gempa dari endpoint /geohazard/earthquake/filter.
class EarthquakeEvent {
  final String id;
  final String judul;
  final String lokasi;
  final String date;
  final String timeZone;
  final double magnitude;
  final double kedalaman;
  final LatLng point;
  final String intensitas;
  final bool berpotensiTsunami;

  const EarthquakeEvent({
    required this.id,
    required this.judul,
    required this.lokasi,
    required this.date,
    required this.timeZone,
    required this.magnitude,
    required this.kedalaman,
    required this.point,
    required this.intensitas,
    required this.berpotensiTsunami,
  });

  /// Mengembalikan null jika latitude/longitude kosong atau tidak valid.
  static EarthquakeEvent? tryParse(Map<String, dynamic> json) {
    final lat = (json['latitude'] as num?)?.toDouble();
    final lng = (json['longitude'] as num?)?.toDouble();

    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;

    return EarthquakeEvent(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? '').toString(),
      lokasi: (json['lokasi'] ?? '').toString(),
      date: (json['local_datetime'] ?? json['date'] ?? '').toString(),
      timeZone: (json['time_zone'] ?? json['zone'] ?? '').toString(),
      magnitude: (json['magnitude'] as num?)?.toDouble() ?? 0,
      kedalaman: (json['kedalaman'] as num?)?.toDouble() ?? 0,
      point: LatLng(lat, lng),
      intensitas: (json['intensitas'] ?? '').toString(),
      berpotensiTsunami: json['berpotensi_tsunami'] == true,
    );
  }
}

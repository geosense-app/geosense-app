import '../utils/geo_distance.dart';

class TitikPantau {
  const TitikPantau({
    required this.id,
    required this.nama,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String nama;
  final double latitude;
  final double longitude;

  TitikPantau copyWith({
    String? id,
    String? nama,
    double? latitude,
    double? longitude,
  }) {
    return TitikPantau(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  double distanceTo(double targetLatitude, double targetLongitude) {
    return haversineDistanceMeters(
      latitude,
      longitude,
      targetLatitude,
      targetLongitude,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'nama': nama,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  static TitikPantau? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final Object? id = raw['id'];
    final Object? nama = raw['nama'];
    final Object? lat = raw['latitude'];
    final Object? lon = raw['longitude'];
    if (id is! String || id.trim().isEmpty) return null;
    if (nama is! String || nama.trim().isEmpty) return null;
    if (lat is! num || lon is! num) return null;
    final double latValue = lat.toDouble();
    final double lonValue = lon.toDouble();
    if (!isValidCoordinates(latValue, lonValue)) return null;
    return TitikPantau(
      id: id,
      nama: nama.trim(),
      latitude: latValue,
      longitude: lonValue,
    );
  }
}

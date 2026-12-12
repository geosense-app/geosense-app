// Represents an OpenStreetMap assembly point and computes local distance.
import 'dart:math' as math;

class TitikKumpul {
  const TitikKumpul({
    required this.id,
    required this.nama,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String? nama;
  final double latitude;
  final double longitude;

  double distanceFrom(double latitude, double longitude) {
    const double earthRadiusMeters = 6371000;
    final double lat1 = _radians(latitude);
    final double lat2 = _radians(this.latitude);
    final double deltaLat = _radians(this.latitude - latitude);
    final double deltaLng = _radians(this.longitude - longitude);
    final double haversine = (math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.pow(math.sin(deltaLng / 2), 2))
        .clamp(0, 1)
        .toDouble();
    return earthRadiusMeters *
        2 *
        math.atan2(math.sqrt(haversine), math.sqrt(1 - haversine));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}

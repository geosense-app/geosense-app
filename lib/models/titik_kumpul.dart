// Represents an OpenStreetMap assembly point and computes local distance.
import '../utils/geo_distance.dart';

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
    return haversineDistanceMeters(
      latitude,
      longitude,
      this.latitude,
      this.longitude,
    );
  }
}

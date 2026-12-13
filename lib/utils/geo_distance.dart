import 'dart:math' as math;

const double _earthRadiusMeters = 6371000;

bool isValidLatitude(double? value) =>
    value != null && value.isFinite && value >= -90 && value <= 90;

bool isValidLongitude(double? value) =>
    value != null && value.isFinite && value >= -180 && value <= 180;

bool isValidCoordinates(double? latitude, double? longitude) =>
    isValidLatitude(latitude) && isValidLongitude(longitude);

double haversineDistanceMeters(
  double fromLatitude,
  double fromLongitude,
  double toLatitude,
  double toLongitude,
) {
  final double lat1 = _radians(fromLatitude);
  final double lat2 = _radians(toLatitude);
  final double deltaLat = _radians(toLatitude - fromLatitude);
  final double deltaLon = _radians(toLongitude - fromLongitude);
  final double haversine =
      (math.pow(math.sin(deltaLat / 2), 2) +
              math.cos(lat1) *
                  math.cos(lat2) *
                  math.pow(math.sin(deltaLon / 2), 2))
          .clamp(0, 1)
          .toDouble();
  return _earthRadiusMeters *
      2 *
      math.atan2(math.sqrt(haversine), math.sqrt(1 - haversine));
}

String formatDistanceMeters(double meters, {bool useDecimalComma = false}) {
  if (meters < 1000) {
    return '${meters.round()} m';
  }
  final String km = (meters / 1000).toStringAsFixed(1);
  return useDecimalComma ? '${km.replaceAll('.', ',')} km' : '$km km';
}

double _radians(double degrees) => degrees * math.pi / 180;

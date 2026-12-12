import 'package:geolocator/geolocator.dart';

enum LocationAccessStatus {
  available,
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  unavailable,
}

class LocationAccessResult {
  const LocationAccessResult({required this.status, this.coordinates});

  final LocationAccessStatus status;
  final UserCoordinates? coordinates;
}

class LocationService {
  Future<UserCoordinates?> currentCoordinates() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return null;
    }

    return (await requestForegroundCoordinates()).coordinates;
  }

  Future<LocationAccessResult> requestForegroundCoordinates() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationAccessResult(
        status: LocationAccessStatus.permissionDeniedForever,
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return const LocationAccessResult(
        status: LocationAccessStatus.permissionDenied,
      );
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationAccessResult(
        status: LocationAccessStatus.serviceDisabled,
      );
    }

    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return LocationAccessResult(
      status: LocationAccessStatus.available,
      coordinates: UserCoordinates(position.latitude, position.longitude),
    );
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }
}

class UserCoordinates {
  const UserCoordinates(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

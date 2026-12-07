import 'package:geolocator/geolocator.dart';

import '../../domain/models/geo.dart';

/// A GPS reading. [mocked] is the OS telling us a fake-GPS app produced it (Android); the
/// server refuses those.
class LocationReading {
  const LocationReading(this.point, {this.mocked = false, this.accuracyM});

  final GeoPoint point;
  final bool mocked;
  final double? accuracyM;
}

enum LocationProblem { serviceOff, denied, deniedForever }

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.problem);

  final LocationProblem problem;

  String get message => switch (problem) {
    LocationProblem.serviceOff => 'Turn on location services and try again.',
    LocationProblem.denied => 'Allow location access to find people near you.',
    LocationProblem.deniedForever =>
      'Location access is off for Melt. Turn it on in Settings.',
  };
}

/// Where the device is. There is no way to type a location: it always comes from here.
abstract interface class LocationService {
  /// Asks for permission when needed. Throws [LocationUnavailable].
  Future<LocationReading> current();

  /// Opens the app's settings page (after "denied forever").
  Future<void> openSettings();
}

/// The device's GPS through `geolocator`. City-level accuracy is enough.
class GpsLocationService implements LocationService {
  @override
  Future<LocationReading> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationUnavailable(LocationProblem.serviceOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        throw const LocationUnavailable(LocationProblem.denied);
      case LocationPermission.deniedForever:
        throw const LocationUnavailable(LocationProblem.deniedForever);
      case LocationPermission.whileInUse ||
          LocationPermission.always ||
          LocationPermission.unableToDetermine:
        break;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return LocationReading(
      GeoPoint(position.latitude, position.longitude),
      mocked: position.isMocked,
      accuracyM: position.accuracy,
    );
  }

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();
}

/// Always the same place (tests, desktop demo builds).
class FixedLocationService implements LocationService {
  const FixedLocationService(this.reading);

  final LocationReading reading;

  @override
  Future<LocationReading> current() async => reading;

  @override
  Future<void> openSettings() async {}
}

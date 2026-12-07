import 'dart:math' as math;

/// A point on Earth in degrees. The app never shows one: profiles show a city and a distance.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180;

  /// Rounded to two decimals (about 1 km), which is all the server keeps.
  GeoPoint coarse() => GeoPoint(
    (latitude * 100).roundToDouble() / 100,
    (longitude * 100).roundToDouble() / 100,
  );

  /// Great-circle distance (haversine).
  double distanceKmTo(GeoPoint other) {
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(other.latitude - latitude);
    final dLon = rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(latitude)) *
            math.cos(rad(other.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * earthKm * math.asin(math.min(1, math.sqrt(a)));
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}

/// An accepted location update: where and when.
class LocationFix {
  const LocationFix(this.point, this.at);

  final GeoPoint point;
  final DateTime at;
}

/// What the app shows after a location update: the city, and when the next update is allowed.
class LocationStatus {
  const LocationStatus({
    required this.city,
    required this.updatedAt,
    required this.nextUpdateAt,
  });

  final String city;
  final DateTime updatedAt;
  final DateTime nextUpdateAt;

  bool canUpdate(DateTime now) => !now.isBefore(nextUpdateAt);
}

/// Cities the demo server and demo data name a location after (nearest one wins). A real
/// server reverse-geocodes instead.
const Map<String, GeoPoint> kKnownCities = {
  'Bengaluru': GeoPoint(12.97, 77.59),
  'Mumbai': GeoPoint(19.08, 72.88),
  'Delhi': GeoPoint(28.61, 77.21),
  'Hyderabad': GeoPoint(17.39, 78.49),
  'Chennai': GeoPoint(13.08, 80.27),
  'Kolkata': GeoPoint(22.57, 88.36),
  'Pune': GeoPoint(18.52, 73.86),
  'Goa': GeoPoint(15.50, 73.83),
  'London': GeoPoint(51.51, -0.13),
  'New York': GeoPoint(40.71, -74.01),
  'San Francisco': GeoPoint(37.77, -122.42),
  'Singapore': GeoPoint(1.35, 103.82),
  'Dubai': GeoPoint(25.20, 55.27),
};

String nearestCity(GeoPoint point) {
  var best = kKnownCities.keys.first;
  var bestKm = double.infinity;
  for (final MapEntry(key: city, value: at) in kKnownCities.entries) {
    final km = point.distanceKmTo(at);
    if (km < bestKm) {
      best = city;
      bestKm = km;
    }
  }
  return best;
}

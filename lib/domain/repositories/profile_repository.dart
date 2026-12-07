import '../models/geo.dart';
import '../models/preferences.dart';
import '../models/profile.dart';

/// The signed-in user's own profile, discovery preferences and plan.
class Account {
  const Account({
    required this.me,
    required this.preferences,
    this.premium = false,
    this.location,
  });

  final Profile me;
  final Preferences preferences;
  final bool premium;

  /// The last location shared, and when the next update is allowed. Null until shared.
  final LocationStatus? location;
}

abstract interface class ProfileRepository {
  /// Null until profile setup has been saved once.
  Future<Account?> fetchMe();

  /// Shares the device's GPS position. The server names the city (`Profile.city` is never
  /// typed in) and accepts one update a day; mocked or implausible positions are refused.
  Future<LocationStatus> updateLocation(GeoPoint point, {bool mocked = false});

  /// Creates (end of setup, [birthday] required, location shared first) or replaces the
  /// profile. The city always comes from [updateLocation].
  Future<Account> saveMe(
    Profile me,
    Preferences preferences, {
    DateTime? birthday,
  });

  Future<void> deleteAccount();
}

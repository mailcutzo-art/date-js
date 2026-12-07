import '../models/preferences.dart';
import '../models/profile.dart';

/// The signed-in user's own profile, discovery preferences and plan.
class Account {
  const Account({
    required this.me,
    required this.preferences,
    this.premium = false,
  });

  final Profile me;
  final Preferences preferences;
  final bool premium;
}

abstract interface class ProfileRepository {
  /// Null until profile setup has been saved once.
  Future<Account?> fetchMe();

  /// Creates (end of setup, [birthday] required) or replaces the profile.
  Future<Account> saveMe(
    Profile me,
    Preferences preferences, {
    DateTime? birthday,
  });

  Future<void> deleteAccount();
}

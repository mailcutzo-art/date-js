import 'gender.dart';
import 'looking_for.dart';

/// Allowed ranges of the discovery filters.
const int kMinAgePref = 18;
const int kMaxAgePref = 80;
const int kMinDistanceKm = 1;
const int kMaxDistanceKm = 150;

/// Who the user wants to see, edited in onboarding and in the discovery filters.
class Preferences {
  const Preferences({
    this.interestedIn = const {Gender.woman, Gender.man, Gender.nonBinary},
    this.minAge = 21,
    this.maxAge = 40,
    this.maxDistanceKm = 50,
    this.verifiedOnly = false,
    this.lookingFor = const {},
  });

  /// Default range around someone's own [age] (±5 years, kept within 18–80).
  factory Preferences.around(int age, {Set<Gender>? interestedIn}) {
    final min = (age - 5).clamp(kMinAgePref, kMaxAgePref);
    final max = (age + 5).clamp(kMinAgePref, kMaxAgePref);
    return Preferences(
      interestedIn: interestedIn ?? Gender.values.toSet(),
      minAge: min,
      maxAge: max,
    );
  }

  final Set<Gender> interestedIn;
  final int minAge;
  final int maxAge;
  final int maxDistanceKm;
  final bool verifiedOnly;

  /// Intents to show; empty shows everyone.
  final Set<LookingFor> lookingFor;

  Preferences copyWith({
    Set<Gender>? interestedIn,
    int? minAge,
    int? maxAge,
    int? maxDistanceKm,
    bool? verifiedOnly,
    Set<LookingFor>? lookingFor,
  }) {
    return Preferences(
      interestedIn: interestedIn ?? this.interestedIn,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      lookingFor: lookingFor ?? this.lookingFor,
    );
  }
}

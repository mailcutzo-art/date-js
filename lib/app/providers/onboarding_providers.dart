import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../domain/models/desires.dart';
import '../../domain/models/gender.dart';
import '../../domain/models/interest.dart';
import '../../domain/models/looking_for.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';
import 'theme_providers.dart';

/// The setup steps, in order. [optional] steps carry an "Optional" tag and a Skip button.
enum SetupStep {
  name,
  birthday,
  gender,
  interestedIn,
  lookingFor,
  ageDistance,
  desires(optional: true),
  interests,
  photos,
  about,
  location,
  verify(optional: true),
  done;

  const SetupStep({this.optional = false});
  final bool optional;
}

/// Most photos a profile can have, and the fewest it needs.
const int kMinPhotos = 2;
const int kMaxPhotos = 6;
const int kMaxBioLength = 300;
const int kMaxNameLength = 30;

/// Letters (any script), spaces and hyphens: the first-name rule.
final RegExp _namePattern = RegExp(r'^[\p{L}][\p{L} \-]*$', unicode: true);

/// Null when [name] is a valid first name, else why not.
String? nameError(String name) {
  final t = name.trim();
  // Nothing typed yet: no error, just a disabled button.
  if (t.isEmpty) return null;
  if (t.length > kMaxNameLength) {
    return 'Keep it to $kMaxNameLength characters.';
  }
  if (!_namePattern.hasMatch(t)) {
    return 'Use letters, spaces and hyphens only.';
  }
  return null;
}

bool isValidName(String name) =>
    name.trim().isNotEmpty && nameError(name) == null;

/// Everything the user enters during profile setup. It survives moving between steps and is
/// saved on the device (see [OnboardingController]) so setup resumes after the app is killed.
class OnboardingDraft {
  const OnboardingDraft({
    this.name = '',
    this.birthday,
    this.gender,
    this.genderDetail,
    this.pronouns = '',
    this.showGender = true,
    this.interestedIn = const {},
    this.lookingFor,
    this.minAge,
    this.maxAge,
    this.maxDistanceKm = 50,
    this.desiresConsent,
    this.desires = const {},
    this.desireVisibility = DesireVisibility.onlyMe,
    this.interests = const {},
    this.photoSeeds = const [],
    this.bio = '',
    this.job = '',
    this.heightCm,
    this.city = '',
    this.verified = false,
    this.verifyAnswered = false,
  });

  final String name;
  final DateTime? birthday;
  final Gender? gender;
  final String? genderDetail;
  final String pronouns;
  final bool showGender;
  final Set<Gender> interestedIn;
  final LookingFor? lookingFor;

  /// Null until the age step was passed; then the chosen range.
  final int? minAge;
  final int? maxAge;
  final int maxDistanceKm;

  /// Null until the desires step was answered: true = added, false = skipped.
  final bool? desiresConsent;
  final Set<String> desires;
  final DesireVisibility desireVisibility;
  final Set<String> interests;

  /// The first photo is the cover.
  final List<int> photoSeeds;
  final String bio;
  final String job;
  final int? heightCm;
  final String city;
  final bool verified;

  /// Verification was done or skipped.
  final bool verifyAnswered;

  int? ageAt(DateTime now) {
    final b = birthday;
    if (b == null) return null;
    var age = now.year - b.year;
    if (now.month < b.month || (now.month == b.month && now.day < b.day)) {
      age--;
    }
    return age;
  }

  /// The age range to show on the age step: the saved one, or ±5 years around the user.
  ({int min, int max}) ageRange(DateTime now) {
    final around = Preferences.around(ageAt(now) ?? 25);
    return (min: minAge ?? around.minAge, max: maxAge ?? around.maxAge);
  }

  /// Whether [step] has what it needs to move on.
  bool isComplete(SetupStep step, DateTime now) {
    final age = ageAt(now);
    return switch (step) {
      SetupStep.name => isValidName(name),
      SetupStep.birthday => age != null && age >= kMinAge,
      SetupStep.gender => gender != null,
      SetupStep.interestedIn => interestedIn.isNotEmpty,
      SetupStep.lookingFor => lookingFor != null,
      SetupStep.ageDistance => minAge != null && maxAge != null,
      SetupStep.desires => desiresConsent != null,
      SetupStep.interests =>
        interests.length >= kMinInterests && interests.length <= kMaxInterests,
      SetupStep.photos => photoSeeds.length >= kMinPhotos,
      SetupStep.about =>
        bio.trim().isNotEmpty && bio.trim().length <= kMaxBioLength,
      SetupStep.location => city.trim().isNotEmpty,
      SetupStep.verify => verifyAnswered,
      SetupStep.done => false,
    };
  }

  /// Where setup resumes: the first step that still needs an answer.
  SetupStep firstMissing(DateTime now) {
    for (final step in SetupStep.values) {
      if (!isComplete(step, now)) return step;
    }
    return SetupStep.done;
  }

  OnboardingDraft copyWith({
    String? name,
    DateTime? birthday,
    Gender? gender,
    String? genderDetail,
    bool clearGenderDetail = false,
    String? pronouns,
    bool? showGender,
    Set<Gender>? interestedIn,
    LookingFor? lookingFor,
    int? minAge,
    int? maxAge,
    int? maxDistanceKm,
    bool? desiresConsent,
    Set<String>? desires,
    DesireVisibility? desireVisibility,
    Set<String>? interests,
    List<int>? photoSeeds,
    String? bio,
    String? job,
    int? heightCm,
    bool clearHeight = false,
    String? city,
    bool? verified,
    bool? verifyAnswered,
  }) {
    return OnboardingDraft(
      name: name ?? this.name,
      birthday: birthday ?? this.birthday,
      gender: gender ?? this.gender,
      genderDetail: clearGenderDetail
          ? null
          : (genderDetail ?? this.genderDetail),
      pronouns: pronouns ?? this.pronouns,
      showGender: showGender ?? this.showGender,
      interestedIn: interestedIn ?? this.interestedIn,
      lookingFor: lookingFor ?? this.lookingFor,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
      desiresConsent: desiresConsent ?? this.desiresConsent,
      desires: desires ?? this.desires,
      desireVisibility: desireVisibility ?? this.desireVisibility,
      interests: interests ?? this.interests,
      photoSeeds: photoSeeds ?? this.photoSeeds,
      bio: bio ?? this.bio,
      job: job ?? this.job,
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      city: city ?? this.city,
      verified: verified ?? this.verified,
      verifyAnswered: verifyAnswered ?? this.verifyAnswered,
    );
  }

  Profile toProfile(DateTime now) {
    final pronouns = this.pronouns.trim();
    final job = this.job.trim();
    return Profile(
      id: 'me',
      name: name.trim(),
      age: ageAt(now) ?? kMinAge,
      gender: gender ?? Gender.woman,
      genderDetail: genderDetail,
      pronouns: pronouns.isEmpty ? null : pronouns,
      showGender: showGender,
      photos: [
        for (var i = 0; i < photoSeeds.length; i++)
          ProfilePhoto(id: 'me-$i', seed: photoSeeds[i]),
      ],
      bio: bio.trim(),
      city: city.trim(),
      interests: interests.take(kMaxInterests).toList(),
      verified: verified,
      job: job.isEmpty ? null : job,
      heightCm: heightCm,
      lookingFor: lookingFor,
    );
  }

  Preferences toPreferences(DateTime now) {
    final range = ageRange(now);
    return Preferences(
      interestedIn: interestedIn.isEmpty ? Gender.values.toSet() : interestedIn,
      minAge: range.min,
      maxAge: range.max,
      maxDistanceKm: maxDistanceKm,
    );
  }

  /// The desires to save at the end of setup; null when the user skipped or picked none.
  Desires? toDesires() {
    if (desiresConsent != true || desires.isEmpty) return null;
    return Desires(tags: desires, visibility: desireVisibility);
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'birthday': birthday?.toIso8601String(),
    'gender': gender?.name,
    'genderDetail': genderDetail,
    'pronouns': pronouns,
    'showGender': showGender,
    'interestedIn': [for (final g in interestedIn) g.name],
    'lookingFor': lookingFor?.name,
    'minAge': minAge,
    'maxAge': maxAge,
    'maxDistanceKm': maxDistanceKm,
    'desiresConsent': desiresConsent,
    'desires': [...desires],
    'desireVisibility': desireVisibility.name,
    'interests': [...interests],
    'photoSeeds': photoSeeds,
    'bio': bio,
    'job': job,
    'heightCm': heightCm,
    'city': city,
    'verified': verified,
    'verifyAnswered': verifyAnswered,
  };

  /// Reads a saved draft; anything unreadable is dropped rather than failing setup.
  factory OnboardingDraft.fromJson(Map<String, Object?> j) {
    T? byName<T extends Enum>(List<T> values, Object? name) =>
        values.asNameMap()[name];
    List<Object?> list(Object? v) => v is List ? v : const [];
    return OnboardingDraft(
      name: j['name'] as String? ?? '',
      birthday: DateTime.tryParse('${j['birthday']}'),
      gender: byName(Gender.values, j['gender']),
      genderDetail: j['genderDetail'] as String?,
      pronouns: j['pronouns'] as String? ?? '',
      showGender: j['showGender'] != false,
      interestedIn: {
        for (final g in list(j['interestedIn'])) ?byName(Gender.values, g),
      },
      lookingFor: byName(LookingFor.values, j['lookingFor']),
      minAge: (j['minAge'] as num?)?.toInt(),
      maxAge: (j['maxAge'] as num?)?.toInt(),
      maxDistanceKm: (j['maxDistanceKm'] as num?)?.toInt() ?? 50,
      desiresConsent: j['desiresConsent'] as bool?,
      desires: {
        for (final t in list(j['desires']))
          if (kAllDesireTags.contains(t)) t as String,
      },
      desireVisibility:
          byName(DesireVisibility.values, j['desireVisibility']) ??
          DesireVisibility.onlyMe,
      interests: {...list(j['interests']).whereType<String>()},
      photoSeeds: [
        for (final s in list(j['photoSeeds']))
          if (s is num) s.toInt(),
      ],
      bio: j['bio'] as String? ?? '',
      job: j['job'] as String? ?? '',
      heightCm: (j['heightCm'] as num?)?.toInt(),
      city: j['city'] as String? ?? '',
      verified: j['verified'] == true,
      verifyAnswered: j['verifyAnswered'] == true,
    );
  }
}

/// Holds the setup draft and saves every change on the device (`shared_preferences`), so a
/// killed app reopens setup where the user left it.
class OnboardingController extends Notifier<OnboardingDraft> {
  static const String storageKey = 'melt.onboardingDraft';

  @override
  OnboardingDraft build() {
    final saved = ref.watch(sharedPreferencesProvider)?.getString(storageKey);
    if (saved == null) return const OnboardingDraft();
    try {
      return OnboardingDraft.fromJson(
        (jsonDecode(saved) as Map).cast<String, Object?>(),
      );
    } on Object {
      return const OnboardingDraft();
    }
  }

  void update(OnboardingDraft Function(OnboardingDraft current) change) {
    state = change(state);
    ref
        .read(sharedPreferencesProvider)
        ?.setString(storageKey, jsonEncode(state.toJson()));
  }

  void reset() {
    state = const OnboardingDraft();
    ref.read(sharedPreferencesProvider)?.remove(storageKey);
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );

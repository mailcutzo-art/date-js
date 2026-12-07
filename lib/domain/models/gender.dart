enum Gender {
  woman('Woman'),
  man('Man'),
  nonBinary('Non-binary');

  const Gender(this.label);
  final String label;

  /// How the people of this gender are named in "Interested in" ("Women", "Men", ...).
  String get plural => switch (this) {
    Gender.woman => 'Women',
    Gender.man => 'Men',
    Gender.nonBinary => 'Non-binary people',
  };
}

/// A more specific gender identity, picked from "More options". [base] is the gender it is
/// matched as in discovery; [label] is what the profile shows when the person shows their gender.
class GenderOption {
  const GenderOption(this.label, this.base);

  final String label;
  final Gender base;
}

/// The searchable "More options" list of the gender step.
const List<GenderOption> kMoreGenderOptions = [
  GenderOption('Agender', Gender.nonBinary),
  GenderOption('Bigender', Gender.nonBinary),
  GenderOption('Demiboy', Gender.man),
  GenderOption('Demigirl', Gender.woman),
  GenderOption('Genderfluid', Gender.nonBinary),
  GenderOption('Genderqueer', Gender.nonBinary),
  GenderOption('Gender non-conforming', Gender.nonBinary),
  GenderOption('Pangender', Gender.nonBinary),
  GenderOption('Questioning', Gender.nonBinary),
  GenderOption('Trans man', Gender.man),
  GenderOption('Trans woman', Gender.woman),
  GenderOption('Transfeminine', Gender.woman),
  GenderOption('Transmasculine', Gender.man),
  GenderOption('Two-Spirit', Gender.nonBinary),
];

/// Pronoun suggestions; the field also takes free text (max [kMaxPronounsLength]).
const List<String> kPronounSuggestions = [
  'she/her',
  'he/him',
  'they/them',
  'she/they',
  'he/they',
];

const int kMaxPronounsLength = 20;

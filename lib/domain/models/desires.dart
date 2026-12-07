/// Desires ("what sparks you"): optional, private by default, never part of [Profile] and never
/// sent with discovery cards. Only curated, non-graphic tags exist, so nothing explicit can be
/// published unreviewed.
library;

/// Most desires a person can pick.
const int kMaxDesires = 10;

/// Who can see someone's desires.
enum DesireVisibility {
  /// Nobody but the person (the default).
  onlyMe('Only me', 'Hidden from everyone.'),

  /// Every match.
  matches('Matches only', 'Everyone you match with can see them.'),

  /// Only the matches the person shares them with, from inside a chat.
  chosen('Matches I choose', 'You share them from inside a chat.');

  const DesireVisibility(this.label, this.description);
  final String label;
  final String description;
}

class DesireGroup {
  const DesireGroup(this.id, this.name, this.tags);

  /// Stable id on the wire (`romance`, `adventure`, ...).
  final String id;
  final String name;
  final List<String> tags;
}

const List<DesireGroup> kDesireGroups = [
  DesireGroup('romance', 'Romance', [
    'Slow dates',
    'Love letters',
    'Weekend getaways',
    'Candlelit dinners',
    'Stargazing',
  ]),
  DesireGroup('adventure', 'Adventure', [
    'Spontaneous trips',
    'Trying new things together',
    'Late-night drives',
    'Dancing till late',
  ]),
  DesireGroup('intimacy', 'Intimacy', [
    'Lots of cuddling',
    'Slow mornings',
    'Physical affection',
    'Taking it slow',
    'Deep conversations',
  ]),
  DesireGroup('dynamics', 'Dynamics', [
    'Playful teasing',
    'Taking the lead',
    'Being looked after',
    'Equal partners',
    'Flirty banter',
  ]),
];

/// Every curated tag.
final Set<String> kAllDesireTags = {for (final g in kDesireGroups) ...g.tags};

/// The group of [tag], or null for an unknown tag.
DesireGroup? desireGroupOf(String tag) {
  for (final g in kDesireGroups) {
    if (g.tags.contains(tag)) return g;
  }
  return null;
}

/// The user's own desires.
class Desires {
  const Desires({
    this.tags = const {},
    this.visibility = DesireVisibility.onlyMe,
  });

  final Set<String> tags;
  final DesireVisibility visibility;

  bool get isEmpty => tags.isEmpty;

  /// Ids of the groups that have at least one picked tag.
  Set<String> get groupIds => {for (final t in tags) ?desireGroupOf(t)?.id};

  /// The tags of [groupIds] only.
  Set<String> tagsIn(Set<String> groupIds) => {
    for (final t in tags)
      if (groupIds.contains(desireGroupOf(t)?.id)) t,
  };

  Desires copyWith({Set<String>? tags, DesireVisibility? visibility}) =>
      Desires(
        tags: tags ?? this.tags,
        visibility: visibility ?? this.visibility,
      );

  @override
  bool operator ==(Object other) =>
      other is Desires &&
      other.visibility == visibility &&
      other.tags.length == tags.length &&
      other.tags.containsAll(tags);

  @override
  int get hashCode => Object.hash(visibility, Object.hashAllUnordered(tags));
}

/// Desires between the user and one match, from `GET /conversations/{id}`.
class SharedDesires {
  const SharedDesires({this.theirs, this.mySharedGroups = const {}});

  /// The match's desires the user may see; null when they have not shared any.
  final List<String>? theirs;

  /// Groups the user shared with this match from the chat (on top of "Matches only").
  final Set<String> mySharedGroups;

  bool get theyShared => theirs != null && theirs!.isNotEmpty;

  /// The tags the user's match can see, given the user's own [mine].
  Set<String> visibleToThem(Desires mine) => switch (mine.visibility) {
    DesireVisibility.onlyMe => const {},
    DesireVisibility.matches => mine.tags,
    DesireVisibility.chosen => mine.tagsIn(mySharedGroups),
  };

  /// "3 things in common": only when both sides have shared with each other, else null. It
  /// counts tags both can see, so nothing one-sided is ever revealed.
  int? inCommon(Desires mine) {
    final visible = visibleToThem(mine);
    if (!theyShared || visible.isEmpty) return null;
    return visible.intersection({...theirs!}).length;
  }
}

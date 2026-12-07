/// Interests a person can pick on their profile: at least [kMinInterests], at most
/// [kMaxInterests], from the fixed groups below.
const int kMinInterests = 3;
const int kMaxInterests = 10;

class InterestGroup {
  const InterestGroup(this.name, this.interests);

  final String name;
  final List<String> interests;
}

const List<InterestGroup> kInterestGroups = [
  InterestGroup('Food and drink', [
    'Coffee',
    'Cooking',
    'Foodie',
    'Baking',
    'Street food',
    'Wine tasting',
  ]),
  InterestGroup('Outdoors', [
    'Hiking',
    'Travel',
    'Road trips',
    'Cycling',
    'Camping',
    'Beach days',
    'Dogs',
  ]),
  InterestGroup('Arts and culture', [
    'Art',
    'Books',
    'Photography',
    'Movies',
    'Theatre',
    'Museums',
    'Writing',
  ]),
  InterestGroup('Music and nightlife', [
    'Live music',
    'Dancing',
    'Festivals',
    'Karaoke',
    'Cocktails',
  ]),
  InterestGroup('Wellness', ['Yoga', 'Fitness', 'Running', 'Meditation']),
  InterestGroup('At home', [
    'Gaming',
    'Board games',
    'Podcasts',
    'Cats',
    'Plants',
  ]),
];

/// Every interest, in group order.
final List<String> kAllInterests = [
  for (final g in kInterestGroups) ...g.interests,
];

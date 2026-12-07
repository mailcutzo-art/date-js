import '../../domain/models/conversation.dart';
import '../../domain/models/desires.dart';
import '../../domain/models/gender.dart';
import '../../domain/models/geo.dart';
import '../../domain/models/looking_for.dart';
import '../../domain/models/message.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';

/// JSON shapes of `api/openapi.yaml`. Pure Dart: the fake server uses them too.
typedef Json = Map<String, Object?>;

/// `superLike` -> `super_like`, `nonBinary` -> `non_binary`: enum names on the wire.
String snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

T _enum<T extends Enum>(List<T> values, Object? wire) =>
    values.firstWhere((v) => snake(v.name) == wire);

/// Like [_enum], but null for a missing or unknown value (fields added after v0.1).
T? _enumOrNull<T extends Enum>(List<T> values, Object? wire) {
  for (final v in values) {
    if (snake(v.name) == wire) return v;
  }
  return null;
}

List<String> _strings(Object? v) => [...?(v as List?)?.cast<String>()];

String dateToJson(DateTime t) => t.toUtc().toIso8601String();

DateTime _date(Object? s) => DateTime.parse(s! as String).toLocal();

List<Json> _list(Object? v) => [...?(v as List?)?.cast<Json>()];

Json profileToJson(Profile p) => {
  'id': p.id,
  'name': p.name,
  'age': p.age,
  'gender': snake(p.gender.name),
  'photos': [
    for (final photo in p.photos) {'id': photo.id, 'seed': photo.seed},
  ],
  'bio': p.bio,
  'city': p.city,
  'distanceKm': p.distanceKm,
  'interests': p.interests,
  'verified': p.verified,
  'job': p.job,
  'pronouns': p.pronouns,
  'showGender': p.showGender,
  'genderDetail': p.genderDetail,
  'lookingFor': p.lookingFor == null ? null : snake(p.lookingFor!.name),
  'heightCm': p.heightCm,
};

Profile profileFromJson(Json j) => Profile(
  id: j['id']! as String,
  name: j['name']! as String,
  age: (j['age']! as num).toInt(),
  gender: _enum(Gender.values, j['gender']),
  photos: [
    for (final p in _list(j['photos']))
      // shortcut: photos are artwork seeds until upload ships; url-only photos show seed 0.
      ProfilePhoto(
        id: p['id']! as String,
        seed: (p['seed'] as num?)?.toInt() ?? 0,
      ),
  ],
  bio: j['bio'] as String? ?? '',
  city: j['city'] as String? ?? '',
  distanceKm: (j['distanceKm'] as num?)?.toInt() ?? 0,
  interests: _strings(j['interests']),
  verified: j['verified'] == true,
  job: j['job'] as String?,
  pronouns: j['pronouns'] as String?,
  showGender: j['showGender'] != false,
  genderDetail: j['genderDetail'] as String?,
  lookingFor: _enumOrNull(LookingFor.values, j['lookingFor']),
  heightCm: (j['heightCm'] as num?)?.toInt(),
);

Json preferencesToJson(Preferences p) => {
  'interestedIn': [for (final g in p.interestedIn) snake(g.name)],
  'minAge': p.minAge,
  'maxAge': p.maxAge,
  'maxDistanceKm': p.maxDistanceKm,
  'verifiedOnly': p.verifiedOnly,
  'lookingFor': [for (final l in p.lookingFor) snake(l.name)],
};

Preferences preferencesFromJson(Json j) {
  const d = Preferences();
  return Preferences(
    interestedIn: {
      for (final g in (j['interestedIn'] as List?) ?? const [])
        _enum(Gender.values, g),
    },
    minAge: (j['minAge'] as num?)?.toInt() ?? d.minAge,
    maxAge: (j['maxAge'] as num?)?.toInt() ?? d.maxAge,
    maxDistanceKm: (j['maxDistanceKm'] as num?)?.toInt() ?? d.maxDistanceKm,
    verifiedOnly: j['verifiedOnly'] == true,
    lookingFor: {
      for (final l in (j['lookingFor'] as List?) ?? const [])
        ?_enumOrNull(LookingFor.values, l),
    },
  );
}

/// `Desires` on the wire. Unknown tags (an older catalogue) are dropped on read.
Json desiresToJson(Desires d) => {
  'tags': [...d.tags],
  'visibility': snake(d.visibility.name),
};

Desires desiresFromJson(Json j) => Desires(
  tags: {
    for (final t in _strings(j['tags']))
      if (kAllDesireTags.contains(t)) t,
  },
  visibility:
      _enumOrNull(DesireVisibility.values, j['visibility']) ??
      DesireVisibility.onlyMe,
);

/// `ConversationDesires`: what the user and one match see of each other's desires.
Json sharedDesiresToJson(SharedDesires d) => {
  'theirs': d.theirs,
  'mySharedGroups': [...d.mySharedGroups],
};

SharedDesires sharedDesiresFromJson(Json? j) => j == null
    ? const SharedDesires()
    : SharedDesires(
        theirs: j['theirs'] == null ? null : _strings(j['theirs']),
        mySharedGroups: {..._strings(j['mySharedGroups'])},
      );

/// A `MessageInput`: the local id travels as `clientId`.
Json messageToInput(Message m) => {
  'clientId': m.id,
  'kind': snake(m.kind.name),
  if (m.kind == MessageKind.text) 'text': m.text,
  'imageSeed': ?m.imageSeed,
  'voiceSeconds': ?m.voiceSeconds,
  'videoSeconds': ?m.videoSeconds,
  if (m.kind.isMedia) 'viewOnce': m.viewOnce,
};

DateTime? _dateOrNull(Object? s) => s == null ? null : _date(s);

Message messageFromJson(Json j, {required String myId}) => Message(
  id: j['id']! as String,
  fromMe: j['senderId'] == myId,
  kind: _enum(MessageKind.values, j['kind']),
  sentAt: _date(j['sentAt']),
  text: j['text'] as String? ?? '',
  imageSeed: (j['imageSeed'] as num?)?.toInt(),
  voiceSeconds: (j['voiceSeconds'] as num?)?.toInt(),
  videoSeconds: (j['videoSeconds'] as num?)?.toInt(),
  viewOnce: j['viewOnce'] == true,
  openedAt: _dateOrNull(j['openedAt']),
  status: j['status'] == 'read' ? MessageStatus.read : MessageStatus.sent,
);

/// `OpenedMedia`: the one answer of `POST .../messages/{id}/open`.
OpenedMedia openedMediaFromJson(Json j) => OpenedMedia(
  kind: _enum(MessageKind.values, j['kind']),
  seed: (j['seed']! as num).toInt(),
  openedAt: _date(j['openedAt']),
  videoSeconds: (j['videoSeconds'] as num?)?.toInt(),
);

Json openedMediaToJson(OpenedMedia m) => {
  'kind': snake(m.kind.name),
  'seed': m.seed,
  'openedAt': dateToJson(m.openedAt),
  'videoSeconds': ?m.videoSeconds,
};

/// `LocationUpdate`: a GPS fix. Coordinates go up once a day and never come back down.
Json locationToJson(GeoPoint point, {bool mocked = false, double? accuracyM}) =>
    {
      'latitude': point.latitude,
      'longitude': point.longitude,
      'accuracyM': ?accuracyM,
      'mocked': mocked,
    };

Json locationStatusToJson(LocationStatus s) => {
  'city': s.city,
  'updatedAt': dateToJson(s.updatedAt),
  'nextUpdateAt': dateToJson(s.nextUpdateAt),
};

LocationStatus? locationStatusFromJson(Object? j) => j is Json
    ? LocationStatus(
        city: j['city']! as String,
        updatedAt: _date(j['updatedAt']),
        nextUpdateAt: _date(j['nextUpdateAt']),
      )
    : null;

Conversation conversationFromJson(Json j, {required String myId}) =>
    Conversation(
      id: j['id']! as String,
      other: profileFromJson(j['other']! as Json),
      matchedAt: _date(j['matchedAt']),
      unread: (j['unread'] as num?)?.toInt() ?? 0,
      messages: [
        for (final m in _list(j['messages'])) messageFromJson(m, myId: myId),
      ],
    );

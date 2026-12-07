import 'dart:async';
import 'dart:math';

import '../../domain/models/conversation.dart';
import '../../domain/models/desires.dart';
import '../../domain/models/geo.dart';
import '../../domain/models/message.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/report_reason.dart';
import '../../domain/models/swipe.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/repositories/desires_repository.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/security_repository.dart';
import '../../domain/security/guardrails.dart';
import '../api/api_client.dart';
import 'mock_profiles.dart';

/// DEMO IMPLEMENTATIONS. They keep everything in memory and wait [latency] to feel like a network.
/// They run the same [Guardrails] as the server and refuse with the same [ApiException]s.

/// Runs [rule], turning a refusal into the [ApiException] the API would answer with.
T guarded<T>(T Function() rule) {
  try {
    return rule();
  } on GuardrailViolation catch (e) {
    throw ApiException(e.status, e.code, e.message, retryAt: e.retryAt);
  }
}

/// The demo's device id: one install.
const String kDemoDeviceId = 'demo-device-0000000000';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.latency = const Duration(milliseconds: 600),
    Guardrails? guard,
  }) : guard = guard ?? Guardrails();

  final Duration latency;
  final Guardrails guard;

  static const _demoUser = AuthResult(userId: 'me', onboarded: false);

  AuthResult _signIn() {
    guarded(() => guard.signIn(kDemoDeviceId, _demoUser.userId));
    return _demoUser;
  }

  @override
  Future<void> requestOtp(String phone) async {
    guarded(() => guard.otpRequest(phone, kDemoDeviceId));
    await Future<void>.delayed(latency);
  }

  @override
  Future<AuthResult?> verifyOtp(String phone, String code) async {
    guarded(() => guard.otpAttempt(phone));
    await Future<void>.delayed(latency);
    final correct = code == kDemoOtp;
    guard.otpResult(phone, correct: correct);
    return correct ? _signIn() : null;
  }

  @override
  Future<AuthResult> signInWithGoogle() async => _signIn();

  /// The demo always starts signed out.
  @override
  Future<AuthResult?> restore() async => null;

  @override
  Future<void> signOut() async {}
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({
    this.latency = const Duration(milliseconds: 400),
    Guardrails? guard,
  }) : guard = guard ?? Guardrails();

  final Duration latency;
  final Guardrails guard;
  Account? _account;
  LocationStatus? _location;

  @override
  Future<Account?> fetchMe() async => _account;

  @override
  Future<LocationStatus> updateLocation(
    GeoPoint point, {
    bool mocked = false,
  }) async {
    final fix = guarded(() => guard.location('me', point, mocked: mocked));
    await Future<void>.delayed(latency);
    final status = _location = LocationStatus(
      city: nearestCity(fix.point),
      updatedAt: fix.at,
      nextUpdateAt: guard.nextLocationUpdate('me')!,
    );
    final account = _account;
    if (account != null) {
      _account = Account(
        me: account.me.copyWith(city: status.city),
        preferences: account.preferences,
        premium: account.premium,
        location: status,
      );
    }
    return status;
  }

  /// The city always comes from the last shared location, never from [me].
  @override
  Future<Account> saveMe(
    Profile me,
    Preferences preferences, {
    DateTime? birthday,
  }) async {
    await Future<void>.delayed(latency);
    final city = _location?.city ?? _account?.me.city ?? me.city;
    return _account = Account(
      me: me.copyWith(city: city),
      preferences: preferences,
      location: _location,
    );
  }

  @override
  Future<void> deleteAccount() async => _account = null;
}

class MockDiscoveryRepository implements DiscoveryRepository {
  MockDiscoveryRepository({
    this.latency = const Duration(milliseconds: 500),
    Guardrails? guard,
  }) : guard = guard ?? Guardrails();

  final Duration latency;
  final Guardrails guard;
  int _superLikesUsed = 0;
  static const int freeSuperLikes = 1;

  /// Liked or passed: like the server, they never come back.
  final _swiped = <String>{};

  @override
  Future<List<Profile>> fetchDeck(Preferences prefs) async {
    await Future<void>.delayed(latency);
    return kDemoProfiles.where((p) {
      if (kSeededMatchIds.contains(p.id) || _swiped.contains(p.id)) {
        return false;
      }
      if (!prefs.interestedIn.contains(p.gender)) return false;
      if (p.age < prefs.minAge || p.age > prefs.maxAge) return false;
      if (p.distanceKm > prefs.maxDistanceKm) return false;
      if (prefs.verifiedOnly && !p.verified) return false;
      if (prefs.lookingFor.isNotEmpty &&
          !prefs.lookingFor.contains(p.lookingFor)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<Profile>> fetchLikesYou() async {
    await Future<void>.delayed(latency);
    return kDemoProfiles.where((p) => p.likesYou).toList();
  }

  @override
  Future<SwipeOutcome> swipe(
    Profile profile,
    SwipeAction action, {
    required bool premium,
  }) async {
    if (action == SwipeAction.superLike && !premium) {
      if (_superLikesUsed >= freeSuperLikes) {
        return const SwipeOutcome(matched: false, limitReached: true);
      }
    }
    guarded(
      () =>
          guard.swipe('me', like: action != SwipeAction.pass, premium: premium),
    );
    if (action == SwipeAction.superLike && !premium) _superLikesUsed++;
    _swiped.add(profile.id);
    final liked = action != SwipeAction.pass;
    if (!liked || !profile.likesYou) return const SwipeOutcome(matched: false);
    return SwipeOutcome(
      matched: true,
      conversation: Conversation(
        id: 'c-${profile.id}',
        other: profile,
        matchedAt: DateTime.now(),
      ),
    );
  }
}

class MockChatRepository implements ChatRepository {
  MockChatRepository({
    this.latency = const Duration(milliseconds: 900),
    Random? random,
    DateTime Function()? clock,
    Guardrails? guard,
  }) : _random = random ?? Random(7),
       _clock = clock ?? DateTime.now,
       guard = guard ?? Guardrails(clock: clock);

  final Duration latency;
  final Guardrails guard;

  /// The media of received view-once messages nobody opened yet, by message id.
  final _unopened = <String, ({MessageKind kind, int seed, int? seconds})>{
    'm4v': (kind: MessageKind.image, seed: 77, seconds: null),
  };
  final _openedAt = <String, DateTime>{};
  final DateTime Function() _clock;
  final Random _random;

  static const List<String> _replies = [
    'Haha, I like that. Tell me more?',
    'Okay you have my attention.',
    'We should definitely get coffee this week.',
    'That is such a good answer.',
    'Honestly same.',
  ];

  @override
  Future<List<Conversation>> loadConversations() async {
    final now = _clock();
    final tara = kDemoProfiles[10]; // Tara
    final vikram = kDemoProfiles[11]; // Vikram
    final noor = kDemoProfiles[12]; // Noor, no messages yet
    return [
      Conversation(
        id: 'c-${noor.id}',
        other: noor,
        matchedAt: now.subtract(const Duration(hours: 2)),
        messages: const [],
      ),
      Conversation(
        id: 'c-${tara.id}',
        other: tara,
        matchedAt: now.subtract(const Duration(days: 1)),
        unread: 2,
        messages: [
          Message(
            id: 'm0',
            fromMe: false,
            kind: MessageKind.desiresShared,
            sentAt: now.subtract(const Duration(hours: 6)),
          ),
          Message(
            id: 'm1',
            fromMe: true,
            kind: MessageKind.text,
            text: 'Your hiking photo is unfair. Where was that?',
            sentAt: now.subtract(const Duration(hours: 5)),
            status: MessageStatus.read,
          ),
          Message(
            id: 'm2',
            fromMe: false,
            kind: MessageKind.text,
            text: 'Nandi Hills at sunrise. You should come next time.',
            sentAt: now.subtract(const Duration(hours: 4, minutes: 20)),
          ),
          Message(
            id: 'm3',
            fromMe: false,
            kind: MessageKind.text,
            text: 'Bring snacks.',
            sentAt: now.subtract(const Duration(hours: 4, minutes: 19)),
          ),
        ],
      ),
      Conversation(
        id: 'c-${vikram.id}',
        other: vikram,
        matchedAt: now.subtract(const Duration(days: 3)),
        messages: [
          Message(
            id: 'm4v',
            fromMe: false,
            kind: MessageKind.image,
            viewOnce: true,
            openedAt: _openedAt['m4v'],
            sentAt: now.subtract(const Duration(days: 2, minutes: 2)),
          ),
          Message(
            id: 'm4',
            fromMe: false,
            kind: MessageKind.voice,
            voiceSeconds: 12,
            sentAt: now.subtract(const Duration(days: 2)),
          ),
          Message(
            id: 'm5',
            fromMe: true,
            kind: MessageKind.text,
            text: 'Ha! Okay, Friday it is.',
            sentAt: now.subtract(const Duration(days: 2, minutes: -3)),
            status: MessageStatus.read,
          ),
        ],
      ),
    ];
  }

  final _events = StreamController<ChatEvent>.broadcast();

  @override
  Stream<ChatEvent> events() => _events.stream;

  /// Lets the other demo repositories push live events (a bot sharing desires).
  void emit(ChatEvent event) => _events.add(event);

  /// Every typing frame the app sent, oldest first (tests read it).
  final List<({String conversationId, bool typing})> typingSent = [];

  @override
  void sendTyping(String conversationId, {required bool typing}) =>
      typingSent.add((conversationId: conversationId, typing: typing));

  /// Accepts [message] at once; the other person "reads" it, types and (usually) answers.
  @override
  Future<Message> send(String conversationId, Message message) async {
    guarded(() => guard.message('me', conversationId, message.text));
    unawaited(_answer(conversationId, message));
    return message.copyWith(status: MessageStatus.sent);
  }

  @override
  Future<OpenedMedia> openMedia(String conversationId, String messageId) async {
    final media = _unopened.remove(messageId);
    if (media == null) {
      throw const ApiException(410, 'already_opened', 'Already opened');
    }
    return OpenedMedia(
      kind: media.kind,
      seed: media.seed,
      videoSeconds: media.seconds,
      openedAt: _openedAt[messageId] = _clock(),
    );
  }

  Future<void> _answer(String conversationId, Message sent) async {
    await Future<void>.delayed(latency ~/ 3);
    _events
      ..add(ConversationRead(conversationId))
      ..add(TypingChanged(conversationId, typing: true));
    if (sent.kind.isMedia && sent.viewOnce) {
      _events.add(MessageOpened(conversationId, sent.id, _clock()));
    }
    await Future<void>.delayed(latency);
    if (sent.kind == MessageKind.text || _random.nextBool()) {
      _events.add(
        MessageReceived(
          conversationId,
          Message(
            id: 'r-${_replyId++}',
            fromMe: false,
            kind: MessageKind.text,
            text: _replies[_random.nextInt(_replies.length)],
            sentAt: DateTime.now(),
          ),
        ),
      );
    }
    _events.add(TypingChanged(conversationId, typing: false));
  }

  int _replyId = 0;

  @override
  Future<void> markRead(String conversationId) async {}

  @override
  Future<void> report(String profileId, ReportReason reason) =>
      Future<void>.delayed(latency ~/ 3);

  @override
  Future<void> block(String profileId) => Future<void>.delayed(latency ~/ 3);

  @override
  Future<void> unmatch(String conversationId) =>
      Future<void>.delayed(latency ~/ 3);
}

class MockDesiresRepository implements DesiresRepository {
  MockDesiresRepository({
    this.latency = const Duration(milliseconds: 400),
    this.emit,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration latency;
  final DateTime Function() _clock;

  /// Where a bot's own share is announced (the demo chat's event stream).
  final void Function(ChatEvent event)? emit;

  Desires _mine = const Desires();
  final _myShared = <String, Set<String>>{};
  final _theyShared = <String>{'c-$kDesiresSharedById'};
  int _nextId = 0;

  /// Demo conversation ids are `c-<profile id>`.
  static String _botId(String conversationId) =>
      conversationId.startsWith('c-') ? conversationId.substring(2) : '';

  @override
  Future<Desires> fetchMine() async => _mine;

  @override
  Future<Desires> saveMine(Desires desires) async {
    await Future<void>.delayed(latency);
    return _mine = desires;
  }

  @override
  Future<void> deleteMine() async {
    await Future<void>.delayed(latency);
    _mine = const Desires();
    _myShared.clear();
  }

  @override
  Future<SharedDesires> forConversation(String conversationId) async {
    final theirs = kDemoDesires[_botId(conversationId)];
    return SharedDesires(
      theirs: _theyShared.contains(conversationId) ? theirs : null,
      mySharedGroups: {...?_myShared[conversationId]},
    );
  }

  @override
  Future<ShareOutcome> share(
    String conversationId,
    Set<String> groupIds,
  ) async {
    await Future<void>.delayed(latency);
    final before = _myShared[conversationId] ?? const <String>{};
    _myShared[conversationId] = {...groupIds};
    final added = groupIds.difference(before).isNotEmpty;
    if (added) unawaited(_reciprocate(conversationId));
    return ShareOutcome(
      desires: await forConversation(conversationId),
      message: added
          ? Message(
              id: 'd-${_nextId++}',
              fromMe: true,
              kind: MessageKind.desiresShared,
              sentAt: _clock(),
            )
          : null,
    );
  }

  /// A bot with desires shares them back once, a moment later.
  Future<void> _reciprocate(String conversationId) async {
    if (_theyShared.contains(conversationId)) return;
    if (kDemoDesires[_botId(conversationId)] == null) return;
    await Future<void>.delayed(latency * 2);
    _theyShared.add(conversationId);
    emit?.call(
      MessageReceived(
        conversationId,
        Message(
          id: 'd-${_nextId++}',
          fromMe: false,
          kind: MessageKind.desiresShared,
          sentAt: _clock(),
        ),
      ),
    );
  }
}

class MockSecurityRepository implements SecurityRepository {
  /// Every report, oldest first (tests read it).
  final List<SecurityEventType> reported = [];

  @override
  Future<void> report(SecurityEventType type, {String? screen}) async =>
      reported.add(type);
}

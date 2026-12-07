import 'dart:io';

import 'package:date_js/data/api/api_client.dart';
import 'package:date_js/data/api/api_repositories.dart';
import 'package:date_js/data/api/token_store.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/domain/models/geo.dart';
import 'package:date_js/domain/models/looking_for.dart';
import 'package:date_js/domain/models/message.dart';
import 'package:date_js/domain/models/preferences.dart';
import 'package:date_js/domain/models/profile.dart';
import 'package:date_js/domain/models/report_reason.dart';
import 'package:date_js/domain/models/swipe.dart';
import 'package:date_js/domain/repositories/auth_repository.dart';
import 'package:date_js/domain/repositories/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/fake_api_server.dart';

/// The API repositories against the local fake server, over real HTTP and WebSocket.
void main() {
  late FakeApiServer server;
  late MemoryTokenStore store;
  late ApiClient api;

  ApiClient client() => ApiClient(
    baseUrl: Uri.parse('http://127.0.0.1:${server.port}/v1'),
    tokens: store,
  );

  setUp(() async {
    HttpOverrides.global =
        null; // flutter_test fakes HttpClient; these tests need the real one
    server = await FakeApiServer.start(
      botDelay: const Duration(milliseconds: 20),
    );
    store = MemoryTokenStore();
    api = client();
  });
  tearDown(() => server.close());

  const phone = '+919876543210';
  const bengaluru = GeoPoint(12.97, 77.59);
  const me = Profile(
    id: 'ignored',
    name: 'Sam',
    age: 0,
    gender: Gender.man,
    photos: [
      ProfilePhoto(id: 'a', seed: 1),
      ProfilePhoto(id: 'b', seed: 2),
    ],
    interests: ['Coffee', 'Hiking', 'Books'],
    city: 'Bengaluru',
  );

  /// Signs in and finishes setup; returns the user id.
  Future<String> onboard() async {
    final auth = await ApiAuthRepository(api).verifyOtp(phone, kDemoOtp);
    await ApiProfileRepository(api).updateLocation(bengaluru);
    await ApiProfileRepository(api)
        .saveMe(me, const Preferences(), birthday: DateTime(1998, 5, 1));
    return auth!.userId;
  }

  Future<void> eventually(bool Function() check) async {
    for (var i = 0; i < 200 && !check(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(check(), isTrue);
  }

  test('log in, set up, feed, match, chat and live reply', () async {
    final auth = ApiAuthRepository(api);
    final profiles = ApiProfileRepository(api);
    final discovery = ApiDiscoveryRepository(api);
    final chat = ApiChatRepository(api);

    // Log in: a wrong code is refused, the right one signs in to setup.
    await auth.requestOtp(phone);
    expect(await auth.verifyOtp(phone, '000000'), isNull);
    final session = (await auth.verifyOtp(phone, kDemoOtp))!;
    expect(session.onboarded, isFalse);
    expect(await profiles.fetchMe(), isNull);

    // Detail collection: the location comes first (from GPS), and names the city.
    final location = await profiles.updateLocation(bengaluru);
    expect(location.city, 'Bengaluru');
    final account = await profiles.saveMe(
      me,
      const Preferences(),
      birthday: DateTime(1998, 5, 1),
    );
    expect(account.me.id, session.userId);
    expect(account.me.age, greaterThanOrEqualTo(28));
    expect(account.me.interests, me.interests);

    // A fresh app start restores the session and the profile.
    final restored = (await ApiAuthRepository(client()).restore())!;
    expect(restored.userId, session.userId);
    expect((await ApiProfileRepository(client()).fetchMe())!.me.name, 'Sam');

    // Feed
    final events = <ChatEvent>[];
    final sub = chat.events().listen(events.add);
    final deck = await discovery.fetchDeck(const Preferences());
    expect(deck, isNotEmpty);
    final aria = deck.firstWhere((p) => p.name == 'Aria');

    // Match
    final outcome = await discovery.swipe(
      aria,
      SwipeAction.like,
      premium: false,
    );
    expect(outcome.matched, isTrue);
    final match = outcome.conversation!;
    expect(match.other.id, aria.id);
    expect(
      (await discovery.fetchDeck(const Preferences())).map((p) => p.id),
      isNot(contains(aria.id)),
      reason: 'matched people leave the feed',
    );

    // Chat: send (idempotent on the client id), then the bot reads, types and answers live.
    await eventually(() => server.isOnline(session.userId));
    final draft = Message(
      id: 'local-1',
      fromMe: true,
      kind: MessageKind.text,
      text: 'Hi Aria!',
      sentAt: DateTime.now(),
    );
    final sent = await chat.send(match.id, draft);
    expect(sent.fromMe, isTrue);
    expect(sent.text, 'Hi Aria!');
    expect((await chat.send(match.id, draft)).id, sent.id);

    await eventually(() => events.whereType<MessageReceived>().isNotEmpty);
    expect(events.whereType<ConversationRead>(), isNotEmpty);
    expect(events.whereType<TypingChanged>(), isNotEmpty);
    final reply = events.whereType<MessageReceived>().single;
    expect(reply.conversationId, match.id);
    expect(reply.message.fromMe, isFalse);

    final conversations = await chat.loadConversations();
    final loaded = conversations.single;
    expect(loaded.messages.map((m) => m.fromMe), [true, false]);
    expect(loaded.messages.first.status, MessageStatus.read);
    expect(loaded.unread, 1);
    await chat.markRead(match.id);
    expect((await chat.loadConversations()).single.unread, 0);

    await sub.cancel();
  });

  test('someone liking back later arrives as a live match', () async {
    final userId = await onboard();
    final events = <ChatEvent>[];
    final sub = ApiChatRepository(api).events().listen(events.add);
    await eventually(() => server.isOnline(userId));
    final later = kDemoProfiles.firstWhere((p) => p.verified && !p.likesYou);
    final outcome = await ApiDiscoveryRepository(api)
        .swipe(later, SwipeAction.like, premium: false);
    expect(outcome.matched, isFalse);
    await eventually(() => events.whereType<MatchCreated>().isNotEmpty);
    expect(
      events.whereType<MatchCreated>().single.conversation.other.id,
      later.id,
    );
    await sub.cancel();
  });

  test(
    'an expired access token is refreshed once and the call retried',
    () async {
      await onboard();
      final before = store.tokens!;
      server.expireAccessTokens();
      expect((await ApiProfileRepository(api).fetchMe())!.me.name, 'Sam');
      expect(store.tokens!.refreshToken, isNot(before.refreshToken));
    },
  );

  test('free accounts get one super like', () async {
    await onboard();
    final discovery = ApiDiscoveryRepository(api);
    final deck = await discovery.fetchDeck(const Preferences());
    final first = await discovery.swipe(
      deck[1],
      SwipeAction.superLike,
      premium: false,
    );
    expect(first.limitReached, isFalse);
    final second = await discovery.swipe(
      deck[2],
      SwipeAction.superLike,
      premium: false,
    );
    expect(second.limitReached, isTrue);
  });

  test('report, block and unmatch', () async {
    await onboard();
    final discovery = ApiDiscoveryRepository(api);
    final chat = ApiChatRepository(api);
    final likers = kDemoProfiles.where((p) => p.likesYou).take(2).toList();
    for (final p in likers) {
      await discovery.swipe(p, SwipeAction.like, premium: false);
    }
    final conversations = await chat.loadConversations();
    expect(conversations, hasLength(2));

    await chat.report(likers[0].id, ReportReason.scam);
    await chat.block(likers[0].id);
    await chat.unmatch(
      conversations.firstWhere((c) => c.other.id == likers[1].id).id,
    );
    expect(await chat.loadConversations(), isEmpty);
    expect(
      (await discovery.fetchDeck(const Preferences())).map((p) => p.id),
      isNot(contains(likers[0].id)),
    );
  });

  test('signing out forgets the session; setup validates age', () async {
    final auth = ApiAuthRepository(api);
    await auth.verifyOtp(phone, kDemoOtp);
    await expectLater(
      ApiProfileRepository(api).saveMe(
        me,
        const Preferences(),
        birthday: DateTime.now().subtract(const Duration(days: 365 * 16)),
      ),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'validation_failed'),
      ),
    );
    await auth.signOut();
    expect(store.tokens, isNull);
    expect(await auth.restore(), isNull);
  });

  test(
    'new profile fields round-trip and lookingFor filters the feed',
    () async {
      final auth = await ApiAuthRepository(api).verifyOtp(phone, kDemoOtp);
      final profiles = ApiProfileRepository(api);
      await profiles.updateLocation(bengaluru);
      final account = await profiles.saveMe(
        me.copyWith(
          pronouns: 'he/him',
          showGender: false,
          lookingFor: LookingFor.casual,
          heightCm: 180,
        ),
        const Preferences(lookingFor: {LookingFor.friends}),
        birthday: DateTime(1998, 5, 1),
      );
      expect(account.me.id, auth!.userId);
      expect(account.me.pronouns, 'he/him');
      expect(account.me.showGender, isFalse);
      expect(account.me.lookingFor, LookingFor.casual);
      expect(account.me.heightCm, 180);
      expect(account.preferences.lookingFor, {LookingFor.friends});

      final deck = await ApiDiscoveryRepository(api)
          .fetchDeck(const Preferences(lookingFor: {LookingFor.friends}));
      expect(deck, isNotEmpty);
      expect(deck.every((p) => p.lookingFor == LookingFor.friends), isTrue);
    },
  );

  group('/me/desires', () {
    test('private by default; save, read back and delete', () async {
      await onboard();
      final desires = ApiDesiresRepository(api);
      final empty = await desires.fetchMine();
      expect(empty.isEmpty, isTrue);
      expect(empty.visibility, DesireVisibility.onlyMe);

      const mine = Desires(
        tags: {'Slow dates', 'Stargazing', 'Playful teasing'},
        visibility: DesireVisibility.chosen,
      );
      expect(await desires.saveMine(mine), mine);
      expect(await desires.fetchMine(), mine);

      await desires.deleteMine();
      expect((await desires.fetchMine()).isEmpty, isTrue);
    });

    test('more than 10 desires are refused', () async {
      await onboard();
      await expectLater(
        ApiDesiresRepository(api).saveMine(Desires(tags: {...kAllDesireTags})),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'validation_failed',
          ),
        ),
      );
    });

    test('desires never travel with discover cards', () async {
      await onboard();
      await ApiDesiresRepository(api).saveMine(
        const Desires(
          tags: {'Slow dates'},
          visibility: DesireVisibility.matches,
        ),
      );
      final raw = await api.get('/discover');
      expect('$raw', isNot(contains('desires')));
      expect('$raw', isNot(contains('Slow dates')));
    });

    test('a match sees them only as visibility allows', () async {
      // Two real people who like each other.
      final aStore = store;
      final aApi = api;
      final aId = await onboard();
      final bStore = MemoryTokenStore();
      final bApi = ApiClient(
        baseUrl: Uri.parse('http://127.0.0.1:${server.port}/v1'),
        tokens: bStore,
      );
      final bAuth = await ApiAuthRepository(bApi)
          .verifyOtp('+919800000001', kDemoOtp);
      await ApiProfileRepository(bApi).updateLocation(bengaluru);
      await ApiProfileRepository(bApi).saveMe(
        const Profile(
          id: 'ignored',
          name: 'Riya',
          age: 0,
          gender: Gender.woman,
          photos: [
            ProfilePhoto(id: 'a', seed: 3),
            ProfilePhoto(id: 'b', seed: 4),
          ],
          interests: ['Coffee', 'Books', 'Yoga'],
          city: 'Bengaluru',
        ),
        const Preferences(),
        birthday: DateTime(1997, 2, 1),
      );
      final bId = bAuth!.userId;

      final aDeck = await ApiDiscoveryRepository(aApi)
          .fetchDeck(const Preferences());
      final riya = aDeck.firstWhere((p) => p.id == bId);
      expect(
        (await ApiDiscoveryRepository(
          aApi,
        ).swipe(riya, SwipeAction.like, premium: false)).matched,
        isFalse,
      );
      final bDeck = await ApiDiscoveryRepository(bApi)
          .fetchDeck(const Preferences());
      final sam = bDeck.firstWhere((p) => p.id == aId);
      final outcome = await ApiDiscoveryRepository(bApi)
          .swipe(sam, SwipeAction.like, premium: false);
      expect(outcome.matched, isTrue);
      final conversationId = outcome.conversation!.id;

      final aDesires = ApiDesiresRepository(aApi);
      final bDesires = ApiDesiresRepository(bApi);
      Future<List<String>?> bSeesOfA() async =>
          (await bDesires.forConversation(conversationId)).theirs;

      // Only me: a match without access gets nothing, not even an empty list.
      await aDesires.saveMine(
        const Desires(tags: {'Slow dates', 'Stargazing', 'Playful teasing'}),
      );
      expect(await bSeesOfA(), isNull);

      // Matches only: every match sees all of them.
      await aDesires.saveMine(
        const Desires(
          tags: {'Slow dates', 'Stargazing', 'Playful teasing'},
          visibility: DesireVisibility.matches,
        ),
      );
      expect(
        await bSeesOfA(),
        unorderedEquals(['Slow dates', 'Stargazing', 'Playful teasing']),
      );

      // Matches I choose: nothing until shared from the chat, then only those groups.
      await aDesires.saveMine(
        const Desires(
          tags: {'Slow dates', 'Stargazing', 'Playful teasing'},
          visibility: DesireVisibility.chosen,
        ),
      );
      expect(await bSeesOfA(), isNull);
      final shared = await aDesires.share(conversationId, {'romance'});
      expect(shared.message?.kind, MessageKind.desiresShared);
      expect(shared.message?.fromMe, isTrue);
      expect(shared.desires.mySharedGroups, {'romance'});
      expect(await bSeesOfA(), unorderedEquals(['Slow dates', 'Stargazing']));

      // B gets the system line in the conversation.
      final bChat = (await ApiChatRepository(
        bApi,
      ).loadConversations()).firstWhere((c) => c.id == conversationId);
      expect(
        bChat.messages.where((m) => m.kind == MessageKind.desiresShared),
        hasLength(1),
      );
      expect(bChat.messages.last.fromMe, isFalse);

      // "In common" needs both sides: one-sided data is never revealed.
      final aMine = await aDesires.fetchMine();
      final aView = await aDesires.forConversation(conversationId);
      expect(aView.theirs, isNull);
      expect(aView.inCommon(aMine), isNull);
      await bDesires.saveMine(
        const Desires(
          tags: {'Stargazing', 'Love letters'},
          visibility: DesireVisibility.matches,
        ),
      );
      final both = await aDesires.forConversation(conversationId);
      expect(both.inCommon(aMine), 1);

      // Stopping the share hides them again; deleting removes them everywhere.
      await aDesires.share(conversationId, {});
      expect(await bSeesOfA(), isNull);
      await aDesires.saveMine(
        const Desires(
          tags: {'Slow dates'},
          visibility: DesireVisibility.matches,
        ),
      );
      expect(await bSeesOfA(), ['Slow dates']);
      await aDesires.deleteMine();
      expect(await bSeesOfA(), isNull);
      expect(aStore.tokens, isNotNull);
      expect(bStore.tokens, isNotNull);
    });

    test('a bot match shares back once the user shares', () async {
      final userId = await onboard();
      final chat = ApiChatRepository(api);
      final events = <ChatEvent>[];
      final sub = chat.events().listen(events.add);
      await eventually(() => server.isOnline(userId));
      final aria = kDemoProfiles.firstWhere((p) => p.id == 'p1');
      final match = (await ApiDiscoveryRepository(
        api,
      ).swipe(aria, SwipeAction.like, premium: false)).conversation!;
      final desires = ApiDesiresRepository(api);
      expect((await desires.forConversation(match.id)).theirs, isNull);
      // The app switches "Only me" to "Matches I choose" before it shares.
      await desires.saveMine(
        const Desires(
          tags: {'Slow dates'},
          visibility: DesireVisibility.chosen,
        ),
      );
      await desires.share(match.id, {'romance'});
      await eventually(
        () => events.whereType<MessageReceived>().any(
          (e) => e.message.kind == MessageKind.desiresShared,
        ),
      );
      final view = await desires.forConversation(match.id);
      expect(view.theirs, kDemoDesires['p1']);
      expect(view.inCommon(await desires.fetchMine()), 1);
      await sub.cancel();
    });
  });

  test('typing frames reach the server and the other person', () async {
    final userId = await onboard();
    final chat = ApiChatRepository(api);
    final sub = chat.events().listen((_) {});
    await eventually(() => server.isOnline(userId));
    final aria = kDemoProfiles.firstWhere((p) => p.id == 'p1');
    final match = (await ApiDiscoveryRepository(
      api,
    ).swipe(aria, SwipeAction.like, premium: false)).conversation!;
    chat.sendTyping(match.id, typing: true);
    chat.sendTyping(match.id, typing: false);
    await eventually(() => server.clientFrames.length >= 2);
    expect(server.clientFrames, [
      {'type': 'typing', 'conversationId': match.id, 'typing': true},
      {'type': 'typing', 'conversationId': match.id, 'typing': false},
    ]);
    await sub.cancel();
  });
}

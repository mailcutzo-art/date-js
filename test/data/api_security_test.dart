import 'dart:convert';
import 'dart:io';

import 'package:date_js/data/api/api_client.dart';
import 'package:date_js/data/api/api_repositories.dart';
import 'package:date_js/data/api/device_identity.dart';
import 'package:date_js/data/api/token_store.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/domain/models/geo.dart';
import 'package:date_js/domain/models/message.dart';
import 'package:date_js/domain/models/preferences.dart';
import 'package:date_js/domain/models/profile.dart';
import 'package:date_js/domain/models/report_reason.dart';
import 'package:date_js/domain/models/swipe.dart';
import 'package:date_js/domain/repositories/auth_repository.dart';
import 'package:date_js/domain/repositories/chat_repository.dart';
import 'package:date_js/domain/repositories/security_repository.dart';
import 'package:date_js/domain/security/guardrails.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/fake_api_server.dart';

/// The server-side guardrails, over real HTTP and WebSocket.
void main() {
  late FakeApiServer server;
  late DateTime now;
  const bengaluru = GeoPoint(12.97, 77.59);

  setUp(() async {
    HttpOverrides.global = null;
    now = DateTime.now();
    server = await FakeApiServer.start(
      botDelay: const Duration(milliseconds: 20),
      clock: () => now,
    );
  });
  tearDown(() => server.close());

  ApiClient client({String? device, Set<DeviceFlag> flags = const {}}) =>
      ApiClient(
        baseUrl: Uri.parse('http://127.0.0.1:${server.port}/v1'),
        tokens: MemoryTokenStore(),
        device: MemoryDeviceIdStore(device),
        integrity: () async => flags,
      );

  Matcher refused(String code) =>
      throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

  Profile person(String name, Gender gender) => Profile(
    id: 'ignored',
    name: name,
    age: 0,
    gender: gender,
    photos: const [
      ProfilePhoto(id: 'a', seed: 1),
      ProfilePhoto(id: 'b', seed: 2),
    ],
  );

  /// Signs in and finishes setup on [api]; returns the user id.
  Future<String> onboard(ApiClient api, String phone, {Profile? me}) async {
    final auth = await ApiAuthRepository(api).verifyOtp(phone, kDemoOtp);
    final profiles = ApiProfileRepository(api);
    await profiles.updateLocation(bengaluru);
    await profiles.saveMe(
      me ?? person('Sam', Gender.man),
      const Preferences(),
      birthday: DateTime(1998, 5, 1),
    );
    return auth!.userId;
  }

  Future<void> eventually(bool Function() check) async {
    for (var i = 0; i < 200 && !check(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(check(), isTrue);
  }

  group('device', () {
    test(
      'emulators, rooted phones and requests without a device id are refused',
      () async {
        await expectLater(
          ApiAuthRepository(client(flags: {DeviceFlag.emulator}))
              .requestOtp('+919800000001'),
          refused('device_not_allowed'),
        );
        await expectLater(
          ApiAuthRepository(client(flags: {DeviceFlag.compromised}))
              .requestOtp('+919800000001'),
          refused('device_not_allowed'),
        );
        final http = HttpClient();
        final request = await http.postUrl(
          Uri.parse('http://127.0.0.1:${server.port}/v1/auth/otp/request'),
        );
        request.write(jsonEncode({'phone': '+919800000001'}));
        final response = await request.close();
        expect(response.statusCode, 400);
        expect(await utf8.decodeStream(response), contains('device_required'));
        http.close();
      },
    );

    test('the command-line server lets emulators in for development', () async {
      final dev = await FakeApiServer.start(allowEmulators: true);
      addTearDown(dev.close);
      final api = ApiClient(
        baseUrl: Uri.parse('http://127.0.0.1:${dev.port}/v1'),
        tokens: MemoryTokenStore(),
        integrity: () async => {DeviceFlag.emulator},
      );
      await ApiAuthRepository(api).requestOtp('+919800000001');
    });

    test('a fourth account on one device pauses the device', () async {
      const device = 'shared-phone-0000000000';
      for (var i = 1; i <= 3; i++) {
        await ApiAuthRepository(client(device: device))
            .verifyOtp('+91980000000$i', kDemoOtp);
      }
      await expectLater(
        ApiAuthRepository(client(device: device))
            .verifyOtp('+919800000004', kDemoOtp),
        refused('device_suspicious'),
      );
      // Every request from it is refused now, even for an account that signed in before.
      await expectLater(
        ApiAuthRepository(client(device: device)).requestOtp('+919800000001'),
        refused('device_suspicious'),
      );
      // Other devices are not affected.
      await ApiAuthRepository(client()).verifyOtp('+919800000004', kDemoOtp);
    });

    test('signing in and out over and over pauses the device', () async {
      final api = client(device: 'login-loop-000000000000');
      final auth = ApiAuthRepository(api);
      for (var i = 0; i < 6; i++) {
        await auth.verifyOtp('+919800000001', kDemoOtp);
        await auth.signOut();
      }
      await expectLater(
        auth.verifyOtp('+919800000001', kDemoOtp),
        refused('device_suspicious'),
      );
    });
  });

  group('OTP', () {
    test('numbers must be in the +country format', () async {
      await expectLater(
        ApiAuthRepository(client()).requestOtp('98765'),
        refused('invalid_phone'),
      );
    });

    test('three codes per number, then wait', () async {
      final auth = ApiAuthRepository(client());
      for (var i = 0; i < 3; i++) {
        await auth.requestOtp('+919800000001');
      }
      await expectLater(
        auth.requestOtp('+919800000001'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'rate_limited')
              .having((e) => e.retryAt, 'retryAt', isNotNull),
        ),
      );
    });

    test('five wrong codes lock sign-in, even with the right code', () async {
      final auth = ApiAuthRepository(client());
      for (var i = 0; i < 5; i++) {
        expect(await auth.verifyOtp('+919800000001', '000000'), isNull);
      }
      await expectLater(
        auth.verifyOtp('+919800000001', kDemoOtp),
        refused('otp_locked'),
      );
      now = now.add(const Duration(minutes: 16));
      expect(await auth.verifyOtp('+919800000001', kDemoOtp), isNotNull);
    });
  });

  group('location', () {
    test(
      'setup needs a shared location; the city comes from it, not the app',
      () async {
        final api = client();
        await ApiAuthRepository(api).verifyOtp('+919800000001', kDemoOtp);
        final profiles = ApiProfileRepository(api);
        final me = person('Sam', Gender.man).copyWith(city: 'Paris');
        await expectLater(
          profiles.saveMe(
            me,
            const Preferences(),
            birthday: DateTime(1998, 5, 1),
          ),
          refused('location_required'),
        );
        final status = await profiles.updateLocation(bengaluru);
        expect(status.city, 'Bengaluru');
        expect(
          status.nextUpdateAt,
          status.updatedAt.add(const Duration(hours: 24)),
        );
        final account = await profiles.saveMe(
          me,
          const Preferences(),
          birthday: DateTime(1998, 5, 1),
        );
        expect(account.me.city, 'Bengaluru');
        expect(account.location?.city, 'Bengaluru');
        // Editing the profile cannot change the city either.
        final edited = await profiles.saveMe(
          account.me.copyWith(city: 'Goa'),
          const Preferences(),
        );
        expect(edited.me.city, 'Bengaluru');
      },
    );

    test('once a day; never fake GPS', () async {
      final api = client();
      await onboard(api, '+919800000001');
      final profiles = ApiProfileRepository(api);
      await expectLater(
        profiles.updateLocation(const GeoPoint(13.0, 77.6)),
        refused('location_cooldown'),
      );
      now = now.add(const Duration(hours: 25));
      await expectLater(
        profiles.updateLocation(const GeoPoint(19.08, 72.88), mocked: true),
        refused('location_mocked'),
      );
      final moved = await profiles.updateLocation(const GeoPoint(19.08, 72.88));
      expect(moved.city, 'Mumbai');
      expect((await profiles.fetchMe())!.me.city, 'Mumbai');
      // Another city again within the week: refused.
      now = now.add(const Duration(hours: 25));
      await expectLater(
        profiles.updateLocation(const GeoPoint(28.61, 77.21)),
        refused('location_implausible'),
      );
    });
  });

  group('abuse', () {
    test('copy-paste messages to many matches are stopped', () async {
      // The rule counts the same text across conversations: with a limit of two, two
      // matches are enough to see it.
      final strict = await FakeApiServer.start(
        botDelay: const Duration(milliseconds: 20),
        limits: const GuardrailLimits(duplicateConversations: 2),
      );
      addTearDown(strict.close);
      final api = ApiClient(
        baseUrl: Uri.parse('http://127.0.0.1:${strict.port}/v1'),
        tokens: MemoryTokenStore(),
      );
      await onboard(api, '+919800000002');
      final likers = kDemoProfiles.where((p) => p.likesYou).take(2);
      final chats = [
        for (final p in likers)
          (await ApiDiscoveryRepository(
            api,
          ).swipe(p, SwipeAction.like, premium: false)).conversation!,
      ];
      Message text(int i, String body) => Message(
        id: 'spam-$i',
        fromMe: true,
        kind: MessageKind.text,
        text: body,
        sentAt: DateTime.now(),
      );
      const pitch = 'Hey gorgeous, I make 5k a day trading, ask me how!';
      final chat = ApiChatRepository(api);
      await chat.send(chats[0].id, text(0, pitch));
      await expectLater(
        chat.send(
          chats[1].id,
          text(1, 'hey gorgeous I make 5k a day trading ask me how'),
        ),
        refused('spam_suspected'),
      );
      // Something personal goes through.
      await chat.send(
        chats[1].id,
        text(2, 'Your hiking photo is unfair. Where was that?'),
      );
    });

    test('likes are capped for free members', () async {
      final strict = await FakeApiServer.start(
        limits: const GuardrailLimits(likesPerDay: 2),
      );
      addTearDown(strict.close);
      final api = ApiClient(
        baseUrl: Uri.parse('http://127.0.0.1:${strict.port}/v1'),
        tokens: MemoryTokenStore(),
      );
      await onboard(api, '+919800000001');
      final discovery = ApiDiscoveryRepository(api);
      await discovery.swipe(kDemoProfiles[1], SwipeAction.like, premium: false);
      await discovery.swipe(kDemoProfiles[2], SwipeAction.like, premium: false);
      await expectLater(
        discovery.swipe(kDemoProfiles[3], SwipeAction.like, premium: false),
        refused('like_limit'),
      );
      await discovery.swipe(kDemoProfiles[3], SwipeAction.pass, premium: false);
    });

    test('three reports hide someone from discovery', () async {
      final target = kDemoProfiles[1];
      for (var i = 1; i <= 3; i++) {
        final api = client();
        await onboard(api, '+91980000000$i');
        await ApiChatRepository(api).report(target.id, ReportReason.scam);
      }
      final api = client();
      await onboard(api, '+919800000009');
      final deck = await ApiDiscoveryRepository(api)
          .fetchDeck(const Preferences());
      expect(deck.map((p) => p.id), isNot(contains(target.id)));
    });

    test('screenshot and recording reports reach the server', () async {
      final api = client();
      final userId = await onboard(api, '+919800000001');
      final security = ApiSecurityRepository(api);
      await security.report(SecurityEventType.screenshot);
      await security.report(SecurityEventType.screenRecording);
      expect(server.securityEvents, [
        (userId: userId, type: 'screenshot'),
        (userId: userId, type: 'screen_recording'),
      ]);
    });
  });

  group('view once', () {
    test('the receiver opens it one time; nobody sees it again', () async {
      final aApi = client();
      final bApi = client();
      final aId = await onboard(aApi, '+919800000001');
      final bId = await onboard(
        bApi,
        '+919800000002',
        me: person('Riya', Gender.woman),
      );
      final aEvents = <ChatEvent>[];
      final aSub = ApiChatRepository(aApi).events().listen(aEvents.add);
      await eventually(() => server.isOnline(aId));

      // Mutual like.
      final bAsProfile = person('Riya', Gender.woman).copyWithId(bId);
      final aAsProfile = person('Sam', Gender.man).copyWithId(aId);
      await ApiDiscoveryRepository(aApi)
          .swipe(bAsProfile, SwipeAction.like, premium: false);
      final match = (await ApiDiscoveryRepository(
        bApi,
      ).swipe(aAsProfile, SwipeAction.like, premium: false)).conversation!;

      final sent = await ApiChatRepository(aApi).send(
        match.id,
        Message(
          id: 'photo-1',
          fromMe: true,
          kind: MessageKind.image,
          imageSeed: 4242,
          viewOnce: true,
          sentAt: DateTime.now(),
        ),
      );
      expect(sent.viewOnce, isTrue);
      expect(
        sent.imageSeed,
        isNull,
        reason: 'not even the sender gets it back',
      );

      final bChat = ApiChatRepository(bApi);
      final received = (await bChat.loadConversations()).single.messages.single;
      expect(received.viewOnce, isTrue);
      expect(received.imageSeed, isNull);
      expect(received.opened, isFalse);

      // The sender cannot open it.
      await expectLater(
        ApiChatRepository(aApi).openMedia(match.id, received.id),
        refused('not_recipient'),
      );

      final media = await bChat.openMedia(match.id, received.id);
      expect(media.seed, 4242);
      expect(media.kind, MessageKind.image);
      await expectLater(
        bChat.openMedia(match.id, received.id),
        refused('already_opened'),
      );

      final after = (await bChat.loadConversations()).single.messages.single;
      expect(after.opened, isTrue);
      expect(after.imageSeed, isNull);
      await eventually(() => aEvents.whereType<MessageOpened>().isNotEmpty);
      expect(aEvents.whereType<MessageOpened>().single.messageId, received.id);
      await aSub.cancel();
    });

    test(
      'media is view once unless turned off; videos have a length',
      () async {
        final api = client();
        await onboard(api, '+919800000001');
        final aria = kDemoProfiles.firstWhere((p) => p.id == 'p1');
        final match = (await ApiDiscoveryRepository(
          api,
        ).swipe(aria, SwipeAction.like, premium: false)).conversation!;
        final chat = ApiChatRepository(api);
        final kept = await chat.send(
          match.id,
          Message(
            id: 'v-1',
            fromMe: true,
            kind: MessageKind.video,
            imageSeed: 7,
            videoSeconds: 8,
            sentAt: DateTime.now(),
          ),
        );
        expect(kept.viewOnce, isFalse);
        expect(kept.imageSeed, 7);
        expect(kept.videoSeconds, 8);
        await expectLater(
          chat.send(
            match.id,
            Message(
              id: 'v-2',
              fromMe: true,
              kind: MessageKind.video,
              imageSeed: 7,
              videoSeconds: 600,
              sentAt: DateTime.now(),
            ),
          ),
          refused('validation_failed'),
        );
      },
    );

    test('a bot opens view-once media and the sender hears about it', () async {
      final api = client();
      final userId = await onboard(api, '+919800000001');
      final chat = ApiChatRepository(api);
      final events = <ChatEvent>[];
      final sub = chat.events().listen(events.add);
      await eventually(() => server.isOnline(userId));
      final aria = kDemoProfiles.firstWhere((p) => p.id == 'p1');
      final match = (await ApiDiscoveryRepository(
        api,
      ).swipe(aria, SwipeAction.like, premium: false)).conversation!;
      final sent = await chat.send(
        match.id,
        Message(
          id: 'p-1',
          fromMe: true,
          kind: MessageKind.image,
          imageSeed: 9,
          viewOnce: true,
          sentAt: DateTime.now(),
        ),
      );
      await eventually(() => events.whereType<MessageOpened>().isNotEmpty);
      expect(events.whereType<MessageOpened>().single.messageId, sent.id);
      await sub.cancel();
    });
  });
}

extension on Profile {
  /// The same person as seen by others (their server id).
  Profile copyWithId(String id) =>
      Profile(id: id, name: name, age: 28, gender: gender, photos: photos);
}

import 'package:date_js/app/providers/chat_providers.dart';
import 'package:date_js/app/providers/device_providers.dart';
import 'package:date_js/app/providers/repository_providers.dart';
import 'package:date_js/app/providers/session_providers.dart';
import 'package:date_js/app/shell/refusals.dart';
import 'package:date_js/core/security/device_security.dart';
import 'package:date_js/data/api/api_client.dart';
import 'package:date_js/data/mock/mock_repositories.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/geo.dart';
import 'package:date_js/domain/models/message.dart';
import 'package:date_js/domain/repositories/chat_repository.dart';
import 'package:date_js/domain/repositories/security_repository.dart';
import 'package:date_js/domain/security/guardrails.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  SessionState? session,
  List<Override> overrides = const [],
}) async {
  usePhone(tester);
  await tester.pumpWidget(
    testApp(session: session ?? signedIn(), overrides: overrides),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MainNavBar)));
}

Future<void> _openChat(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const ValueKey('nav-Chats')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  final f = find.bySemanticsLabel(RegExp(label)).last;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('View once', () {
    testWidgets('a received photo opens one time, then shows "Opened"', (
      tester,
    ) async {
      await _pump(tester);
      await _openChat(tester, 'Vikram');
      expect(find.text('Photo · view once'), findsOneWidget);
      expect(find.text('Tap to view'), findsOneWidget);

      await tester.tap(find.text('Tap to view'));
      await tester.pumpAndSettle();
      expect(find.text('View once · gone when you close it'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close').last);
      await tester.pumpAndSettle();
      expect(find.text('View once · gone when you close it'), findsNothing);
      expect(find.text('Opened'), findsOneWidget);
      expect(find.text('Tap to view'), findsNothing);

      // Nothing to tap any more.
      await tester.tap(find.text('Opened'));
      await tester.pumpAndSettle();
      expect(find.text('View once · gone when you close it'), findsNothing);
    });

    testWidgets('photos and videos are sent view once by default', (
      tester,
    ) async {
      await _pump(tester);
      await _openChat(tester, 'Tara');
      await _tapLabel(tester, r'^Send a photo or video$');
      expect(find.text('Send a photo or video'), findsWidgets);
      await tester.tap(find.text('Video'));
      await tester.pumpAndSettle();
      expect(find.text('Video · view once'), findsOneWidget);
      // The demo match opens it at once and the sender sees it.
      expect(find.text('Opened'), findsOneWidget);
    });

    testWidgets('turning view once off keeps the photo in the chat', (
      tester,
    ) async {
      final container = await _pump(tester);
      await _openChat(tester, 'Tara');
      await _tapLabel(tester, r'^Send a photo or video$');
      await tester.tap(find.byType(MeltSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      expect(find.text('Photo · view once'), findsNothing);
      final sent = container
          .read(conversationProvider('c-p11'))!
          .messages
          .lastWhere((m) => m.fromMe);
      expect(sent.kind, MessageKind.image);
      expect(sent.viewOnce, isFalse);
    });

    testWidgets('a second open says it was already opened', (tester) async {
      final container = await _pump(tester);
      final chat = container.read(chatRepositoryProvider);
      await chat.openMedia('c-p12', 'm4v');
      await expectLater(
        chat.openMedia('c-p12', 'm4v'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'already_opened'),
        ),
      );
    });
  });

  testWidgets('a received message asking for money gets a warning', (
    tester,
  ) async {
    final container = await _pump(tester);
    await _openChat(tester, 'Tara');
    final chat = container.read(chatRepositoryProvider) as MockChatRepository;
    chat.emit(
      MessageReceived(
        'c-p11',
        Message(
          id: 'scam-1',
          fromMe: false,
          kind: MessageKind.text,
          text:
              'My card is blocked, can you send money on UPI? I will return it',
          sentAt: kTestNow,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Never send money, gift cards or codes to someone you haven\'t met.',
      ),
      findsOneWidget,
    );
  });

  group('Device', () {
    testWidgets('a release build refuses an emulator', (tester) async {
      usePhone(tester);
      await tester.pumpWidget(
        testApp(
          session: signedIn(),
          overrides: [
            deviceSecurityProvider.overrideWithValue(
              FakeDeviceSecurity(const DeviceIntegrity({DeviceFlag.emulator})),
            ),
            devicePolicyProvider.overrideWithValue(
              const DevicePolicy(release: true),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Melt can\'t run on this device'), findsOneWidget);
      expect(
        find.text('It looks like an emulator or simulator.'),
        findsOneWidget,
      );
      expect(find.byType(MainNavBar), findsNothing);
    });

    testWidgets('debug builds let developers use emulators', (tester) async {
      await _pump(
        tester,
        overrides: [
          deviceSecurityProvider.overrideWithValue(
            FakeDeviceSecurity(const DeviceIntegrity({DeviceFlag.emulator})),
          ),
          devicePolicyProvider.overrideWithValue(
            const DevicePolicy(release: false),
          ),
        ],
      );
      expect(find.byType(MainNavBar), findsOneWidget);
    });

    testWidgets('recording hides the app; screenshots are reported', (
      tester,
    ) async {
      final security = FakeDeviceSecurity();
      final reports = MockSecurityRepository();
      await _pump(
        tester,
        overrides: [
          deviceSecurityProvider.overrideWithValue(security),
          securityRepositoryProvider.overrideWithValue(reports),
        ],
      );
      security.emit(CaptureEvent.recordingStarted);
      await tester.pumpAndSettle();
      expect(find.text('Screen recording is on'), findsOneWidget);
      security.emit(CaptureEvent.recordingStopped);
      await tester.pumpAndSettle();
      expect(find.text('Screen recording is on'), findsNothing);

      security.emit(CaptureEvent.screenshot);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Screenshots aren\'t allowed'), findsOneWidget);
      expect(reports.reported, [
        SecurityEventType.screenRecording,
        SecurityEventType.screenshot,
      ]);
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });
  });

  group('Location', () {
    testWidgets('Privacy shows when the location can change next', (
      tester,
    ) async {
      await _pump(
        tester,
        session: SessionState(
          stage: AuthStage.signedIn,
          me: kTestMe,
          location: LocationStatus(
            city: 'Bengaluru',
            updatedAt: kTestNow.subtract(const Duration(hours: 2)),
            nextUpdateAt: kTestNow.add(const Duration(hours: 22)),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('nav-Profile')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      expect(find.text('Next update tomorrow at 1:30 PM'), findsOneWidget);
      await tester.tap(find.text('Next update tomorrow at 1:30 PM'));
      await tester.pump();
      expect(
        find.text('You can update your location once a day'),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('sharing from Privacy names the city from GPS', (tester) async {
      final container = await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('nav-Profile')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('From your phone\'s GPS. Can\'t be typed in.'),
      );
      await tester.pumpAndSettle();
      expect(container.read(sessionProvider).location?.city, 'Bengaluru');
      expect(find.textContaining('Next update'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });
  });

  test('refusals read as friendly messages', () {
    final now = DateTime(2026, 10, 14, 12);
    expect(
      refusalMessage(
        ApiException(
          429,
          'location_cooldown',
          'x',
          retryAt: now.add(const Duration(minutes: 20)),
        ),
        now: now,
      )?.description,
      'You can update it once a day. Try again in 20 min.',
    );
    expect(
      refusalMessage(const ApiException(403, 'device_suspicious', 'x'))?.title,
      'Sign-in paused on this device',
    );
    expect(refusalMessage(const ApiException(500, 'boom', 'x')), isNull);
    expect(refusalMessage(StateError('offline')), isNull);
    expect(formatRetry(DateTime(2026, 10, 20, 9), now), 'on 20 Oct');
  });
}

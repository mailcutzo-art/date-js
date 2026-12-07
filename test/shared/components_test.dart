import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/message.dart';
import 'package:date_js/shared/widgets/interest_chips.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:date_js/shared/widgets/match_overlay.dart';
import 'package:date_js/shared/widgets/message_bubble.dart';
import 'package:date_js/shared/widgets/otp_field.dart';
import 'package:date_js/shared/widgets/photos_grid.dart';
import 'package:date_js/shared/widgets/step_progress_header.dart';
import 'package:date_js/shared/widgets/typing_indicator.dart';
import 'package:date_js/shared/widgets/verified_badge.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/melt_test_harness.dart';

void main() {
  group('OtpField', () {
    testWidgets('fills the boxes and completes at six digits', (tester) async {
      useGoldenViewport(tester);
      String? done;
      await tester.pumpWidget(
        meltApp(
          Padding(
            padding: const EdgeInsets.all(24),
            child: OtpField(onCompleted: (c) => done = c),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '12345');
      await tester.pump();
      expect(done, isNull);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(done, '123456');
    });

    testWidgets('ignores anything that is not a digit', (tester) async {
      useGoldenViewport(tester);
      await tester.pumpWidget(
        meltApp(
          Padding(
            padding: const EdgeInsets.all(24),
            child: OtpField(onCompleted: (_) {}),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'ab12');
      await tester.pump();
      expect(find.text('a'), findsNothing);
      expect(find.text('1'), findsOneWidget);
    });
  });

  group('MessageBubble', () {
    final at = DateTime(2026, 10, 14, 9, 41);

    testWidgets('text bubble shows the text and the time', (tester) async {
      useGoldenViewport(tester);
      await tester.pumpWidget(
        meltApp(
          MessageBubble(
            showTime: true,
            message: Message(
              id: '1',
              fromMe: false,
              kind: MessageKind.text,
              text: 'Hello there',
              sentAt: at,
            ),
          ),
        ),
      );
      expect(find.text('Hello there'), findsOneWidget);
      expect(find.text('9:41 AM'), findsOneWidget);
    });

    testWidgets(
      'your messages show a delivery tick that turns blue when read',
      (tester) async {
        useGoldenViewport(tester);
        for (final status in MessageStatus.values) {
          await tester.pumpWidget(
            meltApp(
              MessageBubble(
                message: Message(
                  id: '1',
                  fromMe: true,
                  kind: MessageKind.text,
                  text: 'Hi',
                  sentAt: at,
                  status: status,
                ),
              ),
            ),
          );
          expect(find.byType(MeltIcon), findsOneWidget, reason: '$status');
        }
      },
    );

    testWidgets('voice note toggles between play and pause', (tester) async {
      useGoldenViewport(tester);
      await tester.pumpWidget(
        meltApp(
          MessageBubble(
            message: Message(
              id: 'v',
              fromMe: false,
              kind: MessageKind.voice,
              voiceSeconds: 12,
              sentAt: at,
            ),
          ),
        ),
      );
      expect(find.text('0:12'), findsOneWidget);
      await tester.tap(find.byType(MeltPressable));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(MeltPressable));
      await tester.pump();
    });

    testWidgets('image bubble renders generated artwork', (tester) async {
      useGoldenViewport(tester);
      await tester.pumpWidget(
        meltApp(
          MessageBubble(
            message: Message(
              id: 'i',
              fromMe: true,
              kind: MessageKind.image,
              imageSeed: 5,
              sentAt: at,
            ),
          ),
        ),
      );
      expect(find.byType(CustomPaint), findsWidgets);
    });
  });

  testWidgets('TypingIndicator animates three dots', (tester) async {
    useGoldenViewport(tester);
    await tester.pumpWidget(meltApp(const TypingIndicator()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TypingIndicator), findsOneWidget);
  });

  testWidgets('MainNavBar reports taps and shows the unread badge', (
    tester,
  ) async {
    useGoldenViewport(tester);
    var tapped = -1;
    await tester.pumpWidget(
      meltApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: MainNavBar(
            currentIndex: 0,
            onTap: (i) => tapped = i,
            items: const [
              NavItem(icon: MeltIcons.discover, label: 'Discover'),
              NavItem(icon: MeltIcons.cards, label: 'Matches'),
              NavItem(icon: MeltIcons.chats, label: 'Chats', badge: 3),
            ],
          ),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-Chats')));
    expect(tapped, 2);
  });

  testWidgets(
    'PhotosGrid marks the cover photo and reports add / remove / reorder',
    (tester) async {
      useGoldenViewport(tester);
      var added = 0;
      int? removed;
      (int, int)? moved;
      await tester.pumpWidget(
        meltApp(
          Padding(
            padding: const EdgeInsets.all(16),
            child: PhotosGrid(
              seeds: const [1, 2],
              onAdd: () => added++,
              onRemove: (i) => removed = i,
              onReorder: (from, to) => moved = (from, to),
            ),
          ),
        ),
      );
      expect(find.text('COVER'), findsOneWidget);
      final handle = tester.ensureSemantics();
      await tester.tap(find.bySemanticsLabel('Add photo').first);
      expect(added, 1);
      await tester.tap(find.bySemanticsLabel('Remove photo 2'));
      expect(removed, 1);

      // Drag the second photo onto the first: it becomes the cover.
      final second = find.bySemanticsLabel(RegExp('Photo 2 of 2'));
      final first = find.bySemanticsLabel('Cover photo');
      final gesture = await tester.startGesture(tester.getCenter(second));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(tester.getCenter(first));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(moved, (1, 0));
      expect(reorderSeeds([1, 2], 1, 0), [2, 1]);
      handle.dispose();
    },
  );

  testWidgets(
    'InterestChips toggles when selectable and is read-only otherwise',
    (tester) async {
      useGoldenViewport(tester);
      String? toggled;
      await tester.pumpWidget(
        meltApp(
          InterestChips(
            interests: const ['Coffee', 'Hiking'],
            selected: const {'Coffee'},
            onToggle: (i) => toggled = i,
          ),
        ),
      );
      await tester.tap(find.text('Hiking'));
      expect(toggled, 'Hiking');

      toggled = null;
      await tester.pumpWidget(
        meltApp(const InterestChips(interests: ['Coffee', 'Hiking'])),
      );
      await tester.tap(find.text('Hiking'));
      expect(toggled, isNull);
    },
  );

  testWidgets('StepProgressHeader hides back on the first step', (
    tester,
  ) async {
    useGoldenViewport(tester);
    await tester.pumpWidget(
      meltApp(const StepProgressHeader(step: 0, total: 7)),
    );
    expect(find.byType(CircleIconButton), findsNothing);
    var back = 0;
    await tester.pumpWidget(
      meltApp(StepProgressHeader(step: 2, total: 7, onBack: () => back++)),
    );
    await tester.tap(find.byType(CircleIconButton));
    expect(back, 1);
  });

  testWidgets('VerifiedBadge is announced to screen readers', (tester) async {
    useGoldenViewport(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(meltApp(const VerifiedBadge()));
    expect(find.bySemanticsLabel('Verified profile'), findsOneWidget);
    handle.dispose();
  });

  group('MatchOverlay', () {
    Future<MatchResult?> open(WidgetTester tester, String tap) async {
      useGoldenViewport(tester);
      MatchResult? result;
      await tester.pumpWidget(
        meltApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async => result = await showMatchOverlay(
                context,
                me: kDemoProfiles[1],
                other: kDemoProfiles[0],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.text('It\'s a match'), findsOneWidget);
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('Send a message resolves to message', (tester) async {
      final result = await open(tester, 'Send a message');
      expect(result?.choice, MatchChoice.message);
      expect(result?.opener, isNull);
    });

    testWidgets('Keep exploring resolves to keepExploring', (tester) async {
      final result = await open(tester, 'Keep exploring');
      expect(result?.choice, MatchChoice.keepExploring);
    });

    testWidgets('an opener chip resolves to message with that opener', (
      tester,
    ) async {
      final openers = matchOpeners(kDemoProfiles[1], kDemoProfiles[0]);
      expect(openers, hasLength(3));
      final result = await open(tester, openers.first);
      expect(result?.choice, MatchChoice.message);
      expect(result?.opener, openers.first);
    });
  });
}

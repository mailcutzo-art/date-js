import 'package:date_js/app/providers/chat_providers.dart';
import 'package:date_js/app/providers/desires_providers.dart';
import 'package:date_js/app/providers/repository_providers.dart';
import 'package:date_js/core/utils/chat_time.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/data/mock/mock_repositories.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/conversation.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/repositories/chat_repository.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  usePhone(tester);
  await tester.pumpWidget(testApp(session: signedIn()));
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
  final f = find.bySemanticsLabel(label).last;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Saves [desires] as the user's own (through the provider, as settings would).
Future<void> _saveMine(
  WidgetTester tester,
  ProviderContainer container,
  Desires desires,
) async {
  final save = container.read(myDesiresProvider.notifier).save(desires);
  await tester.pumpAndSettle();
  await save;
}

void main() {
  group('Chat', () {
    testWidgets('typing sends at most one frame every 3 s, then stops', (
      tester,
    ) async {
      final container = await _pump(tester);
      final chat = container.read(chatRepositoryProvider) as MockChatRepository;
      await _openChat(tester, 'Vikram');

      final field = find.byType(EditableText);
      for (final text in ['H', 'He', 'Hey', 'Hey t', 'Hey th']) {
        await tester.enterText(field, text);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(chat.typingSent, [(conversationId: 'c-p12', typing: true)]);

      // Still typing after the interval: one keep-alive.
      await tester.pump(const Duration(seconds: 3));
      await tester.enterText(field, 'Hey there');
      await tester.pump();
      final trues = chat.typingSent.where((f) => f.typing).length;
      expect(trues, lessThanOrEqualTo(2));

      // Clearing the field says "stopped" (after the cooldown at the latest).
      await tester.enterText(field, '');
      await tester.pump(const Duration(seconds: 3));
      expect(chat.typingSent.last.typing, isFalse);

      // Frames never come closer than 3 s apart: 5 s of typing sends at most 2 more.
      final before = chat.typingSent.length;
      for (var i = 0; i < 10; i++) {
        await tester.enterText(field, 'x' * (i + 1));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(chat.typingSent.length - before, lessThanOrEqualTo(2));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('leaving the chat clears "typing" at once', (tester) async {
      final container = await _pump(tester);
      final chat = container.read(chatRepositoryProvider) as MockChatRepository;
      await _openChat(tester, 'Vikram');
      await tester.enterText(find.byType(EditableText), 'Hi');
      await tester.pump();
      expect(chat.typingSent.last.typing, isTrue);
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Back');
      expect(chat.typingSent.last.typing, isFalse);
      handle.dispose();
    });

    testWidgets('sending a message stops typing', (tester) async {
      final container = await _pump(tester);
      final chat = container.read(chatRepositoryProvider) as MockChatRepository;
      await _openChat(tester, 'Vikram');
      await tester.enterText(find.byType(EditableText), 'See you Friday');
      await tester.pump();
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Send');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('See you Friday'), findsOneWidget);
      expect(chat.typingSent.last.typing, isFalse);
      handle.dispose();
    });

    testWidgets('day separators split the conversation by date', (
      tester,
    ) async {
      await _pump(tester);
      // Vikram's messages are from two days ago; a new one lands today.
      await _openChat(tester, 'Vikram');
      final older = formatDayLabel(
        kTestNow.subtract(const Duration(days: 2)),
        kTestNow,
      );
      expect(find.text(older), findsOneWidget);
      expect(find.text('Today'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'Still on?');
      await tester.pump();
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Send');
      expect(find.text('Today'), findsOneWidget);
      expect(find.text(older), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      handle.dispose();
    });

    testWidgets('the ⋯ menu has View profile, Share desires, Unmatch, '
        'Report and Block', (tester) async {
      await _pump(tester);
      await _openChat(tester, 'Vikram');
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Chat options for Vikram');
      for (final item in [
        'View profile',
        'Share desires',
        'Unmatch',
        'Report',
        'Block',
      ]) {
        expect(find.widgetWithText(MeltButton, item), findsOneWidget);
      }
      handle.dispose();
    });

    testWidgets('my messages show their status', (tester) async {
      await _pump(tester);
      await _openChat(tester, 'Vikram');
      final handle = tester.ensureSemantics();
      // The tick is read out with the message (sending, sent or read).
      expect(find.bySemanticsLabel(RegExp(r'\b(Sent|Read)\b')), findsWidgets);
      handle.dispose();
    });
  });

  group('Desires in chat', () {
    testWidgets('a match\'s shared desires open from the system line', (
      tester,
    ) async {
      await _pump(tester);
      await _openChat(tester, 'Tara');
      expect(find.text('Tara shared some desires with you'), findsOneWidget);
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Open what Tara shared');
      expect(find.text('Tara\'s desires'), findsOneWidget);
      for (final tag in kDemoDesires['p11']!) {
        expect(find.text(tag), findsOneWidget);
      }
      handle.dispose();
    });

    testWidgets('one-sided sharing never shows "in common"', (tester) async {
      final container = await _pump(tester);
      await _saveMine(
        tester,
        container,
        const Desires(tags: {'Stargazing', 'Slow dates'}),
      );
      await _openChat(tester, 'Tara');
      // Tara shared, the user did not (Only me): no hint.
      expect(find.textContaining('in common'), findsNothing);
      expect(container.read(desiresInCommonProvider('c-p11')), isNull);
    });

    testWidgets('sharing picks groups, switches Only me to chosen, and '
        'unlocks the in-common hint', (tester) async {
      final container = await _pump(tester);
      await _saveMine(
        tester,
        container,
        const Desires(tags: {'Stargazing', 'Slow dates', 'Playful teasing'}),
      );
      await _openChat(tester, 'Tara');
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Chat options for Tara');
      await tester.tap(find.text('Share desires'));
      await tester.pumpAndSettle();
      expect(find.text('Share desires with Tara'), findsOneWidget);
      expect(find.textContaining('"Only me"'), findsOneWidget);
      // Keep Dynamics private: share Romance only.
      await tester.tap(find.text('Dynamics'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MeltButton, 'Share'));
      await tester.pumpAndSettle();

      expect(find.text('You shared some desires with Tara'), findsOneWidget);
      final mine = container.read(myDesiresProvider).value!;
      expect(mine.visibility, DesireVisibility.chosen);
      // Romance: Stargazing and Slow dates, both on Tara's list.
      expect(find.text('2 things in common'), findsOneWidget);
      expect(container.read(desiresInCommonProvider('c-p11')), 2);
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });

    testWidgets('a match who shares back lands as a system line', (
      tester,
    ) async {
      final container = await _pump(tester);
      await _saveMine(
        tester,
        container,
        const Desires(
          tags: {'Slow dates'},
          visibility: DesireVisibility.chosen,
        ),
      );
      // Aria (p1) has desires but has not shared yet: match with her first.
      final chat = container.read(chatRepositoryProvider) as MockChatRepository;
      chat.emit(
        MatchCreated(
          Conversation(
            id: 'c-p1',
            other: kDemoProfiles.firstWhere((p) => p.id == 'p1'),
            matchedAt: kTestNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final share = container.read(myDesiresProvider.notifier).shareWith(
        'c-p1',
        {'romance'},
      );
      await tester.pumpAndSettle();
      await share;
      await tester.pumpAndSettle();
      final messages = container.read(conversationProvider('c-p1'))!.messages;
      expect(messages.where((m) => m.fromMe), hasLength(1));
      expect(messages.where((m) => !m.fromMe), hasLength(1), reason: 'back');
      final shared = container.read(sharedDesiresProvider('c-p1').future);
      await tester.pumpAndSettle();
      expect((await shared).theirs, kDemoDesires['p1']);
      expect(container.read(desiresInCommonProvider('c-p1')), 1);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('with no desires yet, Share desires offers to add some', (
      tester,
    ) async {
      await _pump(tester);
      await _openChat(tester, 'Vikram');
      final handle = tester.ensureSemantics();
      await _tapLabel(tester, 'Chat options for Vikram');
      await tester.tap(find.text('Share desires'));
      await tester.pumpAndSettle();
      expect(find.text('No desires yet'), findsOneWidget);
      await tester.tap(find.text('Add desires'));
      await tester.pumpAndSettle();
      expect(find.text('Who can see them'.toUpperCase()), findsOneWidget);
      handle.dispose();
    });
  });

  group('Me → Privacy → Desires', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('nav-Profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Desires'));
      await tester.tap(find.text('Desires'));
      await tester.pumpAndSettle();
    }

    testWidgets('edit the chips and visibility, then save', (tester) async {
      final container = await _pump(tester);
      await openSettings(tester);
      MeltButton save() =>
          tester.widget<MeltButton>(find.widgetWithText(MeltButton, 'Save'));
      expect(save().onPressed, isNull, reason: 'nothing changed yet');
      await tester.tap(find.text('Matches only'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Love letters'));
      await tester.tap(find.text('Love letters'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MeltButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Desires saved'), findsOneWidget);
      final mine = container.read(myDesiresProvider).value!;
      expect(mine.tags, {'Love letters'});
      expect(mine.visibility, DesireVisibility.matches);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Delete all asks first, then clears everything', (
      tester,
    ) async {
      final container = await _pump(tester);
      await _saveMine(
        tester,
        container,
        const Desires(
          tags: {'Slow dates', 'Stargazing'},
          visibility: DesireVisibility.matches,
        ),
      );
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.widgetWithText(MeltButton, 'Delete all'),
        300,
        scrollable: find
            .ancestor(
              of: find.text('WHO CAN SEE THEM'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MeltButton, 'Delete all'));
      await tester.pumpAndSettle();
      expect(find.text('Delete all desires?'), findsOneWidget);
      await tester.tap(find.text('Delete all').last);
      await tester.pumpAndSettle();
      expect(find.text('All desires deleted'), findsOneWidget);
      expect(container.read(myDesiresProvider).value!.isEmpty, isTrue);
      await tester.pump(const Duration(seconds: 4));
    });
  });

  testWidgets('a match that arrives later shows a toast with View', (
    tester,
  ) async {
    final container = await _pump(tester);
    final chat = container.read(chatRepositoryProvider) as MockChatRepository;
    final sana = kDemoProfiles.firstWhere((p) => p.id == 'p5');
    chat.emit(
      MatchCreated(Conversation(id: 'c-p5', other: sana, matchedAt: kTestNow)),
    );
    await tester.pumpAndSettle();
    expect(find.text('New match with Sana'), findsOneWidget);
    expect(find.text('It\'s a match'), findsNothing, reason: 'no overlay');
    final handle = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel('View'));
    await tester.pumpAndSettle();
    expect(find.text('You matched with Sana'), findsOneWidget);
    handle.dispose();
  });
}

import 'package:date_js/app/providers/chat_providers.dart';
import 'package:date_js/app/providers/discover_providers.dart';
import 'package:date_js/app/providers/session_providers.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/domain/models/looking_for.dart';
import 'package:date_js/domain/models/preferences.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<ProviderContainer> pumpSignedIn(
  WidgetTester tester, {
  bool premium = false,
}) async {
  usePhone(tester);
  await tester.pumpWidget(testApp(session: signedIn(premium: premium)));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MainNavBar)));
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(ValueKey('nav-$label')));
  await tester.pumpAndSettle();
}

void main() {
  group('Discover', () {
    testWidgets('shows a full card with Like, super like and ⋯', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      expect(find.text('Aria, 27'), findsOneWidget);
      expect(find.bySemanticsLabel('Like Aria'), findsOneWidget);
      expect(find.bySemanticsLabel('Super like Aria'), findsOneWidget);
      expect(find.bySemanticsLabel('More options for Aria'), findsOneWidget);
      expect(find.bySemanticsLabel('More about Aria'), findsOneWidget);
      expect(find.text('Long-term partner'), findsWidgets);
      handle.dispose();
    });

    testWidgets('liking someone who likes you shows the match overlay', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await tapLabel(tester, 'Like Aria'); // Aria likes the demo user
      expect(find.text('It\'s a match'), findsOneWidget);
      expect(find.text('You and Aria like each other.'), findsOneWidget);
      expect(
        container.read(conversationsProvider).items.map((c) => c.id),
        contains('c-p1'),
      );

      await tester.tap(find.text('Keep exploring'));
      await tester.pumpAndSettle();
      expect(find.text('It\'s a match'), findsNothing);
      expect(container.read(discoverProvider).liked, contains('p1'));
      // The feed moved on by itself; Aria's card now reads "Liked".
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('You liked Aria'), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'a match goes straight into the chat with the composer focused',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpSignedIn(tester);
        await tapLabel(tester, 'Like Aria');
        await tester.tap(find.text('Send a message'));
        await tester.pumpAndSettle();
        expect(find.text('You matched with Aria'), findsOneWidget);
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.focusNode.hasFocus, isTrue);
        handle.dispose();
      },
    );

    testWidgets('an opener from the overlay fills the composer, unsent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await tapLabel(tester, 'Like Aria');
      final opener = find.byWidgetPredicate(
        (w) =>
            w is MeltPressable &&
            (w.semanticLabel?.startsWith('Use opener:') ?? false),
      );
      expect(opener, findsNWidgets(3));
      final label = tester.widget<MeltPressable>(opener.first).semanticLabel!;
      final text = label.substring('Use opener: '.length);
      await tester.tap(opener.first);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, text);
      expect(
        container.read(conversationProvider('c-p1'))!.hasMessages,
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('a like without a like back turns Liked and moves on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      final feed = find.byType(Scrollable).first;
      // Scroll past Aria: nothing is recorded, and Rohan is on top.
      await tester.drag(feed, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.bySemanticsLabel('Like Rohan'));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Like Rohan'); // Rohan has not liked the user
      expect(find.text('It\'s a match'), findsNothing);
      expect(container.read(discoverProvider).liked, {'p2'});
      final position = tester.state<ScrollableState>(feed).position;
      expect(position.pixels, greaterThan(500), reason: 'scrolled on');
      handle.dispose();
    });

    testWidgets('scrolling past records nothing and ranks them later', (
      tester,
    ) async {
      final container = await pumpSignedIn(tester);
      final first = container.read(discoverProvider).deck.first.id;
      final feed = find.byType(Scrollable).first;
      await tester.drag(feed, const Offset(0, -900));
      await tester.pumpAndSettle();
      final reload = container.read(discoverProvider.notifier).load();
      await tester.pumpAndSettle();
      await reload;
      final deck = container.read(discoverProvider).deck;
      expect(deck.map((p) => p.id), contains(first), reason: 'not a pass');
      expect(deck.first.id, isNot(first), reason: 'unseen people first');
    });

    testWidgets('the name opens the full profile and back returns', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await tapLabel(tester, 'Open Aria\'s full profile');
      expect(find.text('ABOUT'), findsOneWidget);
      expect(find.textContaining('Sunday market regular'), findsOneWidget);
      expect(find.bySemanticsLabel('Like Aria'), findsOneWidget);
      await tapLabel(tester, 'Back');
      expect(find.text('Aria, 27'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('swiping a card sideways shows the details, back returns', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await tester.drag(find.text('Aria, 27'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('BASICS'), findsOneWidget);
      expect(find.text('ABOUT'), findsOneWidget);
      expect(container.read(feedHintSeenProvider), isTrue, reason: 'hint used');
      expect(find.bySemanticsLabel('More about Aria'), findsNothing);
      // The panel scrolls on its own; its Like works too.
      expect(find.bySemanticsLabel('Like Aria'), findsOneWidget);
      await tapLabel(tester, 'Back to Aria\'s photos');
      expect(find.text('BASICS'), findsNothing);
      handle.dispose();
    });

    testWidgets('a vertical drag on a card still scrolls the feed', (
      tester,
    ) async {
      await pumpSignedIn(tester);
      final feed = find.byType(Scrollable).first;
      await tester.drag(find.text('Aria, 27'), const Offset(-20, -400));
      await tester.pumpAndSettle();
      // Everything past the drag slop moved the feed.
      expect(
        tester.state<ScrollableState>(feed).position.pixels,
        greaterThan(350),
      );
      expect(find.text('BASICS'), findsNothing, reason: 'no page change');
    });

    testWidgets('Not for me sends a real pass: they never come back', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await tapLabel(tester, 'More options for Aria');
      await tester.tap(find.text('Not for me'));
      await tester.pumpAndSettle();
      expect(find.text('Aria, 27'), findsNothing);
      expect(find.text('You won\'t see Aria again.'), findsOneWidget);
      final reload = container.read(discoverProvider.notifier).load();
      await tester.pumpAndSettle();
      await reload;
      expect(
        container.read(discoverProvider).deck.map((p) => p.id),
        isNot(contains('p1')),
      );
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });

    testWidgets('Block from the ⋯ menu removes them from the feed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await tapLabel(tester, 'More options for Aria');
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block').last);
      await tester.pumpAndSettle();
      expect(find.text('Aria, 27'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });

    testWidgets('a free account gets one Super Like, then the Premium prompt', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      expect(
        find.bySemanticsLabel('1 of 1 super likes left today'),
        findsOneWidget,
      );
      await tapLabel(tester, 'Super like Aria'); // Aria: matches, overlay
      await tester.tap(find.text('Keep exploring'));
      await tester.pumpAndSettle();
      expect(container.read(discoverProvider).superLikesUsed, 1);
      expect(
        find.bySemanticsLabel('0 of 1 super likes left today'),
        findsOneWidget,
      );
      await tapLabel(tester, 'Super like Rohan'); // limit reached
      expect(find.text('Out of Super Likes'), findsOneWidget);
      expect(container.read(discoverProvider).liked, isNot(contains('p2')));
      handle.dispose();
    });

    testWidgets('filters narrow the feed', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await tapLabel(tester, 'Filters');
      // Show only men.
      await tester.tap(find.widgetWithText(MeltChip, 'Women'));
      await tester.pump();
      await tester.tap(find.widgetWithText(MeltChip, 'Non-binary people'));
      await tester.pump();
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Rohan, 29'), findsOneWidget);
      expect(find.text('Aria, 27'), findsNothing);
      handle.dispose();
    });

    testWidgets('filters can narrow by what people are looking for', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await tapLabel(tester, 'Filters');
      await tester.ensureVisible(find.widgetWithText(MeltChip, 'New friends'));
      await tester.tap(find.widgetWithText(MeltChip, 'New friends'));
      await tester.pump();
      await tester.ensureVisible(find.text('Apply'));
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      final deck = container.read(discoverProvider).deck;
      expect(deck, isNotEmpty);
      expect(deck.every((p) => p.lookingFor == LookingFor.friends), isTrue);
      handle.dispose();
    });

    testWidgets('verified-only is locked until verified or Premium', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await tapLabel(tester, 'Filters');
      await tester.ensureVisible(
        find.bySemanticsLabel('Verified profiles only').last,
      );
      await tester.tap(find.bySemanticsLabel('Verified profiles only').last);
      await tester.pumpAndSettle();
      expect(find.text('Verified-only needs a badge'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the feed scrolls through everyone to the end', (tester) async {
      await pumpSignedIn(tester);
      expect(find.text('That\'s everyone for now'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('That\'s everyone for now'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('That\'s everyone for now'), findsOneWidget);
      expect(find.text('Change filters'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Aria, 27'), findsOneWidget);
      expect(find.text('Melt'), findsOneWidget, reason: 'fixed header');
    });

    testWidgets('an empty feed offers Widen filters and Check back later', (
      tester,
    ) async {
      final container = await pumpSignedIn(tester);
      container
          .read(sessionProvider.notifier)
          .updatePreferences(
            const Preferences(
              interestedIn: {Gender.nonBinary},
              minAge: 70,
              maxAge: 80,
            ),
          );
      await tester.pumpAndSettle();
      expect(find.text('You\'ve seen everyone nearby'), findsOneWidget);
      expect(find.text('Check back later'), findsOneWidget);
      await tester.tap(find.text('Widen filters'));
      await tester.pumpAndSettle();
      final prefs = container.read(preferencesProvider);
      expect(prefs.minAge, 65);
      expect(prefs.maxDistanceKm, 100);
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('Chats', () {
    testWidgets('lists conversations with unread badges and opens one', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await openTab(tester, 'Chats');
      expect(find.text('Tara'), findsOneWidget);
      expect(find.text('Vikram'), findsOneWidget);
      expect(find.text('Bring snacks.'), findsOneWidget);
      expect(find.text('You: Ha! Okay, Friday it is.'), findsOneWidget);

      await tester.tap(find.text('Tara'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nandi Hills at sunrise. You should come next time.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('opening a chat clears its unread count', (tester) async {
      final container = await pumpSignedIn(tester);
      expect(container.read(conversationsProvider).unread, 2);
      await openTab(tester, 'Chats');
      await tester.tap(find.text('Tara'));
      await tester.pumpAndSettle();
      expect(container.read(conversationsProvider).unread, 0);
    });

    testWidgets('sending a message shows it and the reply arrives', (
      tester,
    ) async {
      final container = await pumpSignedIn(tester);
      await openTab(tester, 'Chats');
      await tester.tap(find.text('Tara'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Saturday works for me');
      await tester.pump();
      await tester.tap(
        find.bySemanticsLabel('Send').first,
        warnIfMissed: false,
      );
      // Fallback when semantics are off: the send button is the last CircleIconButton.
      if (find.text('Saturday works for me').evaluate().isEmpty) {
        await tester.tap(find.byType(CircleIconButton).last);
      }
      await tester.pumpAndSettle();
      expect(find.text('Saturday works for me'), findsOneWidget);
      final tara = container.read(conversationProvider('c-p11'))!;
      expect(tara.messages.last.fromMe, isFalse, reason: 'a reply followed');
      expect(tara.unread, 0, reason: 'chat is open');
    });

    testWidgets('blocking removes the conversation', (tester) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await openTab(tester, 'Chats');
      await tester.tap(find.text('Vikram'));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Chat options for Vikram');
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block').last);
      await tester.pumpAndSettle();
      expect(container.read(conversationProvider('c-p12')), isNull);
      expect(find.text('Vikram'), findsNothing);
      handle.dispose();
    });

    testWidgets('reporting asks for a reason and confirms', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await openTab(tester, 'Chats');
      await tester.tap(find.text('Vikram'));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Chat options for Vikram');
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.text('Report Vikram'), findsOneWidget);
      await tester.tap(find.text('Scam or asking for money'));
      await tester.pumpAndSettle();
      expect(find.text('Report sent'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });
  });

  group('Premium', () {
    testWidgets('Likes you is locked until Premium is unlocked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await openTab(tester, 'Matches');
      await tester.tap(find.textContaining('Likes you'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Locked profile, Premium'), findsWidgets);
      expect(find.text('Aria, 27'), findsNothing);

      await tester.tap(
        find.text('3 people like you. Unlock them with Premium.'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Go Premium'), findsWidgets);
      await tester.tap(find.text('Continue with 3 months'));
      await tester.pumpAndSettle();
      expect(find.text('Billing is not connected'), findsOneWidget);
      await tester.tap(find.text('Unlock for demo'));
      await tester.pumpAndSettle();
      expect(container.read(sessionProvider).premium, isTrue);

      expect(find.text('Aria, 27'), findsOneWidget, reason: 'now visible');
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });
  });

  group('Profile tab', () {
    testWidgets('edit profile saves only after a change', (tester) async {
      final handle = tester.ensureSemantics();
      final container = await pumpSignedIn(tester);
      await openTab(tester, 'Profile');
      await tester.tap(find.text('Edit profile').last);
      await tester.pumpAndSettle();

      MeltButton save() =>
          tester.widget<MeltButton>(find.widgetWithText(MeltButton, 'Save'));
      expect(save().onPressed, isNull);
      await tester.enterText(
        find.widgetWithText(TextField, 'Test bio'),
        'New bio',
      );
      await tester.pump();
      expect(save().onPressed, isNotNull);
      await tester.tap(find.widgetWithText(MeltButton, 'Save'));
      await tester.pumpAndSettle();
      expect(container.read(sessionProvider).me!.bio, 'New bio');
      await tester.pump(const Duration(seconds: 4));
      handle.dispose();
    });

    testWidgets('signing out returns to the welcome screen', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await openTab(tester, 'Profile');
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Dating that starts with a real hello.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('privacy toggles flip and Incognito needs Premium', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSignedIn(tester);
      await openTab(tester, 'Profile');
      await tester.tap(find.text('Privacy and safety').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Show my distance'));
      await tester.pumpAndSettle();
      expect(find.text('WHAT OTHERS SEE'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Incognito mode'));
      await tester.pumpAndSettle();
      expect(find.text('Browse privately'), findsOneWidget);
      handle.dispose();
    });
  });
}

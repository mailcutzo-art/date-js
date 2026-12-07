import 'package:date_js/app/providers/chat_providers.dart';
import 'package:date_js/app/providers/onboarding_providers.dart';
import 'package:date_js/app/providers/session_providers.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

/// The whole flow in one go on the demo repositories: sign in, profile setup, the feed, a
/// match, the chat and a reply. Each screen has its own detailed tests; this one checks that
/// they hand over to each other.
void main() {
  testWidgets('sign in to a chat reply, end to end', (tester) async {
    usePhone(tester);
    final now = DateTime.now();
    await tester.pumpWidget(
      testApp(
        // The setup steps are covered in setup_flow_test; prefill them here.
        draft: OnboardingDraft(
          name: 'Sam',
          birthday: DateTime(now.year - 28, now.month, now.day),
          gender: Gender.man,
          interestedIn: {Gender.woman, Gender.man, Gender.nonBinary},
          photoSeeds: [1, 2],
          interests: {'Coffee', 'Hiking', 'Books'},
          city: 'Bengaluru',
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Log in
    await tester.tap(find.text('Continue with phone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pump();
    await tester.tap(find.widgetWithText(MeltButton, 'Send code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();

    // Profile setup
    expect(find.text('Let\'s start with you'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.widgetWithText(MeltButton, 'Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MeltButton, 'Start discovering'));
    await tester.pumpAndSettle();

    // Feed: the saved profile is the session's
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MainNavBar)),
    );
    expect(container.read(sessionProvider).me!.name, 'Sam');
    expect(find.text('Aria, 27'), findsOneWidget);

    // Match (Aria likes the user back)
    await tester.tap(find.bySemanticsLabel('Like').first);
    await tester.pumpAndSettle();
    expect(find.text('It\'s a match!'), findsOneWidget);
    await tester.tap(find.text('Send a message'));
    await tester.pumpAndSettle();
    expect(find.text('You matched with Aria'), findsOneWidget);

    // Chat: send, then the reply arrives over the event stream
    await tester.enterText(find.byType(TextField), 'Hi Aria!');
    await tester.pump();
    await tester.tap(find.byType(CircleIconButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Hi Aria!'), findsOneWidget);
    final chat = container
        .read(conversationsProvider)
        .items
        .firstWhere((c) => c.other.name == 'Aria');
    expect(chat.messages.first.text, 'Hi Aria!');
    expect(chat.messages.last.fromMe, isFalse, reason: 'Aria answered');
    expect(chat.unread, 0, reason: 'the chat is open');
  });
}

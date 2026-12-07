import 'package:date_js/app/providers/chat_providers.dart';
import 'package:date_js/app/providers/desires_providers.dart';
import 'package:date_js/app/providers/onboarding_providers.dart';
import 'package:date_js/app/providers/repository_providers.dart';
import 'package:date_js/app/providers/session_providers.dart';
import 'package:date_js/data/mock/mock_repositories.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/models/looking_for.dart';
import 'package:date_js/shared/widgets/main_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/setup_driver.dart';

/// The whole flow in one go on the demo repositories: sign in, all thirteen setup steps, the
/// feed, a like, the match, the chat and a reply. Each screen has its own detailed tests; this one checks that
/// they hand over to each other.
void main() {
  testWidgets('sign in, all 13 setup steps, like, match, chat and a reply', (
    tester,
  ) async {
    usePhone(tester);
    final now = DateTime.now();
    await tester.pumpWidget(
      testApp(
        // The date wheel has its own tests; everything else is entered here.
        draft: OnboardingDraft(
          birthday: DateTime(now.year - 28, now.month, now.day),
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

    // Profile setup, every step
    final setup = SetupDriver(tester);
    await setup.name('Sam');
    await setup.birthday(28);
    await setup.gender('Man');
    await setup.interestedIn(['Women', 'Men', 'Non-binary people']);
    await setup.lookingFor('Long-term partner');
    await setup.ageDistance();
    await setup.desires(tags: ['Slow dates', 'Stargazing']);
    await setup.interests(['Coffee', 'Hiking', 'Books']);
    await setup.photos(2);
    await setup.about('Coffee first, then mountains.');
    await setup.location();
    await setup.skipVerify();
    await setup.done('Sam');

    // Feed: the saved profile is the session's
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MainNavBar)),
    );
    final me = container.read(sessionProvider).me!;
    expect(me.name, 'Sam');
    expect(me.lookingFor, LookingFor.longTerm);
    expect(find.text('Aria, 27'), findsOneWidget);
    final mine = await container.read(myDesiresProvider.future);
    expect(mine.tags, {'Slow dates', 'Stargazing'});
    expect(mine.visibility, DesireVisibility.onlyMe, reason: 'the default');

    // Like → match (Aria likes the user back)
    final handle = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel('Like Aria'));
    await tester.pumpAndSettle();
    expect(find.text('It\'s a match'), findsOneWidget);
    await tester.tap(find.text('Send a message'));
    await tester.pumpAndSettle();
    expect(find.text('You matched with Aria'), findsOneWidget);

    // Chat: typing goes out, send, then the reply arrives over the event stream
    final repo = container.read(chatRepositoryProvider) as MockChatRepository;
    await tester.enterText(find.byType(EditableText), 'Hi Aria!');
    await tester.pump();
    expect(repo.typingSent.last, (conversationId: 'c-p1', typing: true));
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Hi Aria!'), findsOneWidget);
    expect(repo.typingSent.last.typing, isFalse);
    final chat = container
        .read(conversationsProvider)
        .items
        .firstWhere((c) => c.other.name == 'Aria');
    expect(chat.messages.first.text, 'Hi Aria!');
    expect(chat.messages.last.fromMe, isFalse, reason: 'Aria answered');
    expect(chat.unread, 0, reason: 'the chat is open');
    handle.dispose();
  });
}

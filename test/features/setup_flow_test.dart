import 'dart:convert';

import 'package:date_js/app/providers/desires_providers.dart';
import 'package:date_js/app/providers/onboarding_providers.dart';
import 'package:date_js/app/providers/session_providers.dart';
import 'package:date_js/app/providers/theme_providers.dart';
import 'package:date_js/design_system/design_system.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/domain/models/looking_for.dart';
import 'package:date_js/features/onboarding/setup_screen.dart';
import 'package:date_js/shared/widgets/verified_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';
import '../support/setup_driver.dart';

SessionState get _onboarding =>
    const SessionState(stage: AuthStage.onboarding, phone: '+919876543210');

DateTime _bornYearsAgo(int years) {
  final now = DateTime.now();
  return DateTime(now.year - years, now.month, now.day);
}

/// A draft with every step up to (not including) [step] answered.
OnboardingDraft _draftUpTo(SetupStep step) {
  final all = OnboardingDraft(
    name: 'Sam',
    birthday: _bornYearsAgo(28),
    gender: Gender.man,
    interestedIn: const {Gender.woman},
    lookingFor: LookingFor.longTerm,
    minAge: 23,
    maxAge: 33,
    desiresConsent: false,
    interests: const {'Coffee', 'Hiking', 'Books'},
    photoSeeds: const [1, 2],
    bio: 'Coffee first.',
    city: 'Bengaluru',
    verifyAnswered: true,
  );
  return switch (step) {
    SetupStep.name => OnboardingDraft(birthday: all.birthday),
    SetupStep.birthday => const OnboardingDraft(name: 'Sam'),
    SetupStep.gender => OnboardingDraft(name: 'Sam', birthday: all.birthday),
    SetupStep.interestedIn => OnboardingDraft(
      name: 'Sam',
      birthday: all.birthday,
      gender: Gender.man,
    ),
    SetupStep.lookingFor => OnboardingDraft(
      name: 'Sam',
      birthday: all.birthday,
      gender: Gender.man,
      interestedIn: const {Gender.woman},
    ),
    SetupStep.ageDistance => OnboardingDraft(
      name: 'Sam',
      birthday: all.birthday,
      gender: Gender.man,
      interestedIn: const {Gender.woman},
      lookingFor: LookingFor.longTerm,
    ),
    SetupStep.desires => OnboardingDraft(
      name: 'Sam',
      birthday: all.birthday,
      gender: Gender.man,
      interestedIn: const {Gender.woman},
      lookingFor: LookingFor.longTerm,
      minAge: 23,
      maxAge: 33,
    ),
    SetupStep.interests => _draftUpTo(
      SetupStep.desires,
    ).copyWith(desiresConsent: false),
    SetupStep.photos => _draftUpTo(
      SetupStep.interests,
    ).copyWith(interests: {'Coffee', 'Hiking', 'Books'}),
    SetupStep.about => _draftUpTo(
      SetupStep.photos,
    ).copyWith(photoSeeds: [1, 2]),
    SetupStep.location => _draftUpTo(
      SetupStep.about,
    ).copyWith(bio: 'Coffee first.'),
    SetupStep.verify => _draftUpTo(
      SetupStep.location,
    ).copyWith(city: 'Bengaluru'),
    SetupStep.done => all,
  };
}

Future<SetupDriver> _openAt(WidgetTester tester, SetupStep step) async {
  usePhone(tester);
  await tester.pumpWidget(
    testApp(session: _onboarding, draft: _draftUpTo(step)),
  );
  await tester.pumpAndSettle();
  return SetupDriver(tester);
}

void main() {
  testWidgets('walks all thirteen steps and lands on Discover', (tester) async {
    final d = await _openAt(tester, SetupStep.name);
    await d.name('Sam');
    await d.birthday(28);
    await d.gender('Man');
    await d.interestedIn(['Women', 'Non-binary people']);
    await d.lookingFor('Long-term partner');
    await d.ageDistance();
    await d.desires(tags: ['Slow dates'], visibility: 'Matches only');
    await d.interests(['Coffee', 'Hiking', 'Books']);
    await d.photos(2);
    await d.about('Coffee first, then mountains.');
    await d.location();
    await d.skipVerify();
    await d.done('Sam');

    expect(find.byKey(const ValueKey('nav-Discover')), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const ValueKey('nav-Discover'))),
    );
    final me = container.read(sessionProvider).me!;
    expect(me.name, 'Sam');
    expect(me.lookingFor, LookingFor.longTerm);
    expect(me.photos, hasLength(2));
    expect(container.read(preferencesProvider).interestedIn, {
      Gender.woman,
      Gender.nonBinary,
    });
    final desires = await container.read(myDesiresProvider.future);
    expect(desires.tags, {'Slow dates'});
    expect(desires.visibility, DesireVisibility.matches);
  });

  group('each step', () {
    testWidgets('1. name: validates letters, spaces and hyphens', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.name);
      await tester.enterText(find.byType(EditableText).first, 'R2D2');
      await tester.pump();
      expect(find.text('Use letters, spaces and hyphens only.'), findsOne);
      expect(d.enabled('Continue'), isFalse);
      await tester.enterText(find.byType(EditableText).first, 'Anne-Marie');
      await tester.pump();
      expect(d.enabled('Continue'), isTrue);
    });

    testWidgets('2. birthday: under 18 is blocked with a kind message', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        testApp(
          session: _onboarding,
          draft: OnboardingDraft(name: 'Kid', birthday: _bornYearsAgo(16)),
        ),
      );
      await tester.pumpAndSettle();
      final d = SetupDriver(tester);
      await d.expectTitle('When\'s your birthday?');
      expect(
        find.textContaining('you must be 18 or older to use Melt'),
        findsOneWidget,
      );
      expect(d.enabled('Continue'), isFalse);
    });

    testWidgets('2. birthday: shows the age, not the date', (tester) async {
      usePhone(tester);
      await tester.pumpWidget(
        testApp(
          session: _onboarding,
          draft: OnboardingDraft(name: 'Sam', birthday: _bornYearsAgo(27)),
        ),
      );
      await tester.pumpAndSettle();
      final d = SetupDriver(tester);
      // Name and birthday are both answered: resume lands on gender; go back one step.
      await tester.tap(find.bySemanticsLabel('Back').first);
      await tester.pumpAndSettle();
      await d.birthday(27);
      await d.expectTitle('How do you identify?');
    });

    testWidgets(
      '3. gender: more options, pronouns and the show-gender switch',
      (tester) async {
        final d = await _openAt(tester, SetupStep.gender);
        await d.tapButton('More options');
        await tester.enterText(find.byType(EditableText).last, 'fluid');
        await tester.pumpAndSettle();
        await d.tapText('Genderfluid');
        expect(find.text('Genderfluid'), findsOneWidget);
        expect(d.enabled('Continue'), isTrue);
        await d.tapText('they/them');
        await tester.ensureVisible(find.byType(MeltSwitch));
        await tester.tap(find.byType(MeltSwitch));
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SetupScreen)),
        );
        final draft = container.read(onboardingProvider);
        expect(draft.genderDetail, 'Genderfluid');
        expect(draft.pronouns, 'they/them');
        expect(draft.showGender, isFalse);
        expect(draft.toProfile(DateTime.now()).genderLabel, 'Genderfluid');
      },
    );

    testWidgets('4. interested in: multi-select, at least one', (tester) async {
      final d = await _openAt(tester, SetupStep.interestedIn);
      expect(d.enabled('Continue'), isFalse);
      await d.tapText('Men');
      await d.tapText('Women');
      expect(d.enabled('Continue'), isTrue);
      await d.tapText('Men');
      await d.tapText('Women');
      expect(d.enabled('Continue'), isFalse);
    });

    testWidgets('5. looking for: pick one', (tester) async {
      final d = await _openAt(tester, SetupStep.lookingFor);
      await d.lookingFor('New friends');
      await d.expectTitle('Age and distance');
    });

    testWidgets('6. age and distance: prefilled ±5 years around the user', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.ageDistance);
      expect(find.text('23 to 33'), findsOneWidget);
      expect(find.text('50 km'), findsOneWidget);
      await d.ageDistance();
      await d.expectTitle('What sparks you?');
    });

    testWidgets('7. desires: consent first, then skip leaves nothing saved', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.desires);
      for (final line in [
        'This is optional.',
        'It is hidden from everyone by default.',
        'You choose if and when a match can see it.',
        'You can delete it at any time.',
      ]) {
        expect(find.text(line), findsOneWidget);
      }
      await d.desires();
      await d.expectTitle('What are you into?');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SetupScreen)),
      );
      expect(container.read(onboardingProvider).toDesires(), isNull);
    });

    testWidgets('7. desires: the picker defaults to Only me, at most 10', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.desires);
      await d.tapButton('Add my desires');
      expect(find.text('Only me'), findsOneWidget);
      for (final t in kAllDesireTags.take(11)) {
        await d.tapText(t);
      }
      expect(find.text('10/10'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SetupScreen)),
      );
      final draft = container.read(onboardingProvider);
      expect(draft.desires, hasLength(10));
      expect(draft.toDesires()!.visibility, DesireVisibility.onlyMe);
    });

    testWidgets('8. interests: 3 to 10, the button counts down', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.interests);
      await d.tapText('Coffee');
      expect(d.button('Pick 2 more'), findsOneWidget);
      await d.tapText('Hiking');
      await d.tapText('Books');
      expect(d.enabled('Continue'), isTrue);
      expect(find.text('3/10'), findsOneWidget);
    });

    testWidgets('9. photos: two needed', (tester) async {
      final d = await _openAt(tester, SetupStep.photos);
      await d.photos(2);
      await d.expectTitle('Tell people about you');
    });

    testWidgets('10. about: bio with a live counter, optional height', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.about);
      await tester.enterText(find.byType(EditableText).first, 'Hello');
      await tester.pump();
      expect(find.text('5/300'), findsOneWidget);
      expect(d.enabled('Continue'), isTrue);
    });

    testWidgets('11. location: through the permission sheet', (tester) async {
      final d = await _openAt(tester, SetupStep.location);
      await d.location();
      await d.expectTitle('Get verified');
    });

    testWidgets('12. verify: plays the scan and marks the profile verified', (
      tester,
    ) async {
      final d = await _openAt(tester, SetupStep.verify);
      await tester.tap(d.button('Start verification'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(d.button('Skip'), findsNothing, reason: 'hidden while scanning');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await d.tapButton('Continue');
      expect(find.byType(VerifiedBadge), findsWidgets);
      await d.expectTitle('You\'re all set, Sam!');
    });

    testWidgets('13. done: a preview card and Start exploring', (tester) async {
      final d = await _openAt(tester, SetupStep.done);
      expect(find.text('Sam, 28'), findsWidgets);
      await d.done('Sam');
      expect(find.byKey(const ValueKey('nav-Discover')), findsOneWidget);
    });
  });

  testWidgets('optional steps carry an Optional tag', (tester) async {
    await _openAt(tester, SetupStep.desires);
    expect(find.text('OPTIONAL'), findsOneWidget);
  });

  testWidgets('resumes at the first step still missing', (tester) async {
    final d = await _openAt(tester, SetupStep.photos);
    await d.expectTitle('Add your photos');
  });

  test('the draft survives an app restart (saved on the device)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    first
        .read(onboardingProvider.notifier)
        .update(
          (d) => d.copyWith(
            name: 'Sam',
            gender: Gender.man,
            desiresConsent: true,
            desires: {'Slow dates'},
          ),
        );
    first.dispose();
    expect(
      jsonDecode(prefs.getString(OnboardingController.storageKey)!),
      containsPair('name', 'Sam'),
    );

    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    final draft = second.read(onboardingProvider);
    expect(draft.name, 'Sam');
    expect(draft.gender, Gender.man);
    expect(draft.desires, {'Slow dates'});
    expect(draft.firstMissing(DateTime.now()), SetupStep.birthday);
    second.read(onboardingProvider.notifier).reset();
    expect(prefs.getString(OnboardingController.storageKey), isNull);
    second.dispose();
  });
}

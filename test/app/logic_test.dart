import 'package:date_js/app/providers/onboarding_providers.dart';
import 'package:date_js/app/router/app_routes.dart';
import 'package:date_js/core/utils/chat_time.dart';
import 'package:date_js/core/utils/typing_throttle.dart';
import 'package:date_js/data/api/api_json.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/models/gender.dart';
import 'package:date_js/domain/models/looking_for.dart';
import 'package:date_js/domain/models/profile.dart';
import 'package:date_js/shared/brand/melt_drips.dart';
import 'package:date_js/shared/widgets/match_overlay.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TypingThrottle', () {
    test('at most one frame every 3 s, a keep-alive, then false', () {
      fakeAsync((async) {
        final sent = <(Duration, bool)>[];
        final start = async.elapsed;
        final t = TypingThrottle(
          send: (v) => sent.add((async.elapsed - start, v)),
        );
        // 7 s of steady typing, a keystroke every 200 ms.
        for (var i = 0; i < 35; i++) {
          t.update(typing: true);
          async.elapse(const Duration(milliseconds: 200));
        }
        t.update(typing: false);
        async.elapse(const Duration(seconds: 4));

        expect(sent.first, (Duration.zero, true));
        expect(sent.last.$2, isFalse);
        for (var i = 1; i < sent.length; i++) {
          expect(
            sent[i].$1 - sent[i - 1].$1,
            greaterThanOrEqualTo(const Duration(seconds: 3)),
            reason: 'frames $i and ${i - 1}',
          );
        }
        expect(sent.where((f) => f.$2), hasLength(3), reason: 'keep-alives');
        t.dispose();
      });
    });

    test('a quick clear sends nothing; dispose clears a pending true', () {
      fakeAsync((async) {
        final sent = <bool>[];
        final t = TypingThrottle(send: sent.add);
        t.update(typing: false);
        expect(sent, isEmpty, reason: 'nothing to take back');
        t.update(typing: true);
        t.dispose();
        expect(sent, [true, false]);
        async.elapse(const Duration(seconds: 5));
        expect(sent, [true, false]);
      });
    });
  });

  test('matchOpeners: three lines, from shared interests first', () {
    final me = kDemoProfiles[1].copyWith(interests: ['Hiking', 'Coffee']);
    final aria = kDemoProfiles.firstWhere((p) => p.id == 'p1');
    final openers = matchOpeners(me, aria);
    expect(openers, hasLength(3));
    final shared = aria.interests.where(me.interests.contains).toList();
    expect(shared, isNotEmpty);
    expect(openers.first, contains(shared.first));
    final strangers = matchOpeners(me.copyWith(interests: const []), aria);
    expect(strangers.first, contains(aria.name));
  });

  test('formatDayLabel', () {
    final now = DateTime(2026, 10, 14, 15);
    expect(formatDayLabel(DateTime(2026, 10, 14, 1), now), 'Today');
    expect(formatDayLabel(DateTime(2026, 10, 13, 23), now), 'Yesterday');
    expect(formatDayLabel(DateTime(2026, 10, 10), now), 'Saturday');
    expect(formatDayLabel(DateTime(2026, 9, 2), now), '2 Sep');
    expect(formatDayLabel(DateTime(2025, 9, 2), now), '2 Sep 2025');
  });

  test('AppRoutes.chat carries focus and a draft opener', () {
    expect(AppRoutes.chat('c-p1'), '/chats/c-p1');
    final uri = Uri.parse(
      AppRoutes.chat('c-p1', focus: true, draft: 'Coffee & a walk?'),
    );
    expect(uri.path, '/chats/c-p1');
    expect(uri.queryParameters, {'focus': '1', 'draft': 'Coffee & a walk?'});
  });

  group('Desires', () {
    const mine = Desires(
      tags: {'Slow dates', 'Stargazing', 'Playful teasing'},
      visibility: DesireVisibility.chosen,
    );

    test('groups and per-group tags', () {
      expect(mine.groupIds, {'romance', 'dynamics'});
      expect(mine.tagsIn({'romance'}), {'Slow dates', 'Stargazing'});
    });

    test('what a match may see follows the visibility', () {
      const none = SharedDesires(theirs: ['Stargazing']);
      expect(none.visibleToThem(mine), isEmpty);
      const romance = SharedDesires(
        theirs: ['Stargazing'],
        mySharedGroups: {'romance'},
      );
      expect(romance.visibleToThem(mine), {'Slow dates', 'Stargazing'});
      expect(
        romance.visibleToThem(
          mine.copyWith(visibility: DesireVisibility.onlyMe),
        ),
        isEmpty,
      );
    });

    test('"in common" only when both sides shared', () {
      expect(
        const SharedDesires(mySharedGroups: {'romance'}).inCommon(mine),
        isNull,
        reason: 'they did not share',
      );
      expect(
        const SharedDesires(theirs: ['Stargazing']).inCommon(mine),
        isNull,
        reason: 'the user did not share',
      );
      expect(
        const SharedDesires(
          theirs: ['Stargazing', 'Love letters'],
          mySharedGroups: {'romance'},
        ).inCommon(mine),
        1,
      );
    });

    test('JSON round trip drops unknown tags', () {
      expect(desiresFromJson(desiresToJson(mine)), mine);
      final odd = desiresFromJson({
        'tags': ['Slow dates', 'Something unreviewed'],
        'visibility': 'matches',
      });
      expect(odd.tags, {'Slow dates'});
      expect(odd.visibility, DesireVisibility.matches);
      expect(sharedDesiresFromJson(null).theirs, isNull);
    });
  });

  test('profile JSON keeps the new fields', () {
    const p = Profile(
      id: 'x',
      name: 'Zee',
      age: 30,
      gender: Gender.nonBinary,
      genderDetail: 'Genderfluid',
      pronouns: 'they/them',
      showGender: false,
      lookingFor: LookingFor.exploring,
      heightCm: 170,
      photos: [],
    );
    final back = profileFromJson(profileToJson(p));
    expect(back.genderDetail, 'Genderfluid');
    expect(back.pronouns, 'they/them');
    expect(back.showGender, isFalse);
    expect(back.lookingFor, LookingFor.exploring);
    expect(back.heightCm, 170);
    expect(back.genderLabel, 'Genderfluid');
  });

  test('OnboardingDraft JSON round trip and resume point', () {
    final d = OnboardingDraft(
      name: 'Sam',
      birthday: DateTime(1998, 5, 1),
      gender: Gender.man,
      interestedIn: const {Gender.woman},
      lookingFor: LookingFor.longTerm,
      desiresConsent: true,
      desires: const {'Slow dates'},
      desireVisibility: DesireVisibility.matches,
      photoSeeds: const [3, 1],
    );
    final back = OnboardingDraft.fromJson(d.toJson());
    expect(back.toJson(), d.toJson());
    expect(back.firstMissing(DateTime(2026, 1, 1)), SetupStep.ageDistance);
    expect(back.toDesires()!.visibility, DesireVisibility.matches);
    expect(nameError('Jo-Ann Lee'), isNull);
    expect(nameError('J0'), isNotNull);
    expect(nameError('A' * 31), isNotNull);
  });

  test('meltDripPath: stays in its box, drips below the band, same seed same shape', () {
    const size = Size(400, 100);
    final path = meltDripPath(size, seed: 3, drips: 5, baseline: 0.4);
    final bounds = path.getBounds();
    expect(bounds.left, greaterThanOrEqualTo(-0.5));
    expect(bounds.right, lessThanOrEqualTo(400.5));
    expect(bounds.top, 0);
    expect(bounds.bottom, lessThanOrEqualTo(100.5));
    expect(
      bounds.bottom,
      greaterThan(60),
      reason: 'drips hang well below the band',
    );
    expect(
      path.contains(const Offset(200, 20)),
      isTrue,
      reason: 'band is solid',
    );
    final again = meltDripPath(size, seed: 3, drips: 5, baseline: 0.4);
    expect(again.getBounds(), bounds);
    final shorter = meltDripPath(
      size,
      seed: 3,
      drips: 5,
      baseline: 0.4,
      stretch: 0.5,
    );
    expect(shorter.getBounds().bottom, lessThan(bounds.bottom));
  });
}

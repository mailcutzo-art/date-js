import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:date_js/design_system/icons/google_glyph.dart';
import 'package:date_js/design_system/icons/melt_icon.dart';

import '../support/melt_test_harness.dart';

void main() {
  group('MeltIcons', () {
    test(
      'every glyph parses into a non-empty path inside the 24x24 viewport',
      () {
        for (final icon in MeltIcons.values) {
          expect(icon.glyph.parts, isNotEmpty, reason: icon.name);
          for (final part in icon.glyph.parts) {
            final bounds = part.path.getBounds();
            // Lines (e.g. the dot of the info icon) have a zero-size axis but still draw.
            expect(
              bounds.width + bounds.height,
              greaterThan(0),
              reason: '${icon.name} part is empty',
            );
            expect(bounds.left, greaterThanOrEqualTo(-0.5), reason: icon.name);
            expect(bounds.top, greaterThanOrEqualTo(-0.5), reason: icon.name);
            expect(bounds.right, lessThanOrEqualTo(24.5), reason: icon.name);
            expect(bounds.bottom, lessThanOrEqualTo(24.5), reason: icon.name);
          }
        }
      },
    );

    test('mirrors the Android semantic icon set', () {
      expect(MeltIcons.values.length, 96);
      expect(
        MeltIcons.values.map((e) => e.name),
        containsAll(<String>[
          'home',
          'close',
          'back',
          'users',
          'crown',
          'heart',
          'spark',
          'lock',
          'tvPlay',
          'cake',
          'calendarAdd',
          'hardDrive',
          'micOff',
          'fullscreenExit',
          'discover',
          'chats',
          'cards',
          'gem',
        ]),
      );
    });

    test('glyphs keep the cap/join of the source (butt/miter parts exist)', () {
      final caps = {
        for (final icon in MeltIcons.values)
          for (final part in icon.glyph.parts) part.cap,
      };
      expect(caps, containsAll(<StrokeCap>[StrokeCap.round, StrokeCap.butt]));
    });

    testWidgets('golden sheet: sizes, tints and the Google glyph', (
      tester,
    ) async {
      await expectStateSheetGolden(
        tester,
        'melt_icons',
        [
          for (final icon in [
            MeltIcons.home,
            MeltIcons.users,
            MeltIcons.heart,
            MeltIcons.crown,
            MeltIcons.tvPlay,
            MeltIcons.calendarAdd,
            MeltIcons.cake,
            MeltIcons.hardDrive,
            MeltIcons.mic,
            MeltIcons.fullscreen,
            MeltIcons.settings,
            MeltIcons.trash,
            MeltIcons.discover,
            MeltIcons.chats,
            MeltIcons.cards,
            MeltIcons.gem,
          ])
            GoldenCell(icon.name, MeltIcon(icon, size: 28)),
          const GoldenCell('size 12', MeltIcon(MeltIcons.heart, size: 12)),
          const GoldenCell('size 18', MeltIcon(MeltIcons.heart, size: 18)),
          const GoldenCell('size 28', MeltIcon(MeltIcons.heart, size: 28)),
          const GoldenCell(
            'primary tint',
            MeltIcon(MeltIcons.spark, size: 28, color: Color(0xFFC6005C)),
          ),
          const GoldenCell('google', GoogleGlyph(size: 28)),
        ],
        size: const Size(420, 300),
        cellWidth: 56,
      );
    });
  });
}

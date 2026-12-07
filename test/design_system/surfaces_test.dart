import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:date_js/design_system/components/pastel_card.dart';
import 'package:date_js/design_system/components/section_label.dart';
import 'package:date_js/design_system/components/melt_badge.dart';
import 'package:date_js/design_system/components/melt_card.dart';
import 'package:date_js/design_system/components/melt_separator.dart';
import 'package:date_js/design_system/components/melt_text.dart';
import 'package:date_js/design_system/icons/melt_icon.dart';
import 'package:date_js/design_system/tokens/melt_colors.dart';
import 'package:date_js/design_system/tokens/melt_palette.dart';
import 'package:date_js/design_system/tokens/melt_radius.dart';
import 'package:date_js/design_system/tokens/melt_typography.dart';

import '../support/melt_test_harness.dart';

Widget _top(Widget child) => Align(alignment: Alignment.topLeft, child: child);

BoxDecoration _decorationOf(WidgetTester tester, Type owner) {
  final container = tester.widget<Container>(
    find.descendant(of: find.byType(owner), matching: find.byType(Container)),
  );
  return container.decoration! as BoxDecoration;
}

double _opacityOf(WidgetTester tester, Finder within) => tester
    .widget<AnimatedOpacity>(
      find.descendant(of: within, matching: find.byType(AnimatedOpacity)),
    )
    .opacity;

Widget _sampleCard({VoidCallback? onTap}) => MeltCard(
  onTap: onTap,
  child: const Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MeltCardHeader(
        children: [
          MeltCardTitle('Weekly digest'),
          MeltCardDescription('Every Monday, in your inbox.'),
        ],
      ),
      MeltCardContent(
        child: MeltText('Watch time, streaks and the leaderboard.'),
      ),
      MeltCardFooter(
        children: [
          MeltBadge(text: 'Pro', small: true),
          MeltBadge(text: 'New', variant: MeltBadgeVariant.outline),
        ],
      ),
    ],
  ),
);

void main() {
  group('MeltCard', () {
    testWidgets('paints card colour, 18dp radius and a 1dp border', (
      tester,
    ) async {
      await tester.pumpWidget(
        meltApp(_top(const MeltCard(child: SizedBox(width: 80, height: 40)))),
      );
      var decoration = _decorationOf(tester, MeltCard);
      expect(decoration.color, MeltColors.light.card);
      expect(decoration.borderRadius, MeltRadius.lgAll);
      final border = decoration.border! as Border;
      expect(border.top.width, 1);
      expect(border.top.color, MeltColors.light.border);

      await tester.pumpWidget(
        meltApp(
          _top(const MeltCard(child: SizedBox(width: 80, height: 40))),
          brightness: Brightness.dark,
        ),
      );
      decoration = _decorationOf(tester, MeltCard);
      expect(decoration.color, MeltColors.dark.card);
      expect((decoration.border! as Border).top.color, MeltColors.dark.border);
    });

    testWidgets('honours radius, colour, padding and bordered', (tester) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const MeltCard(
              radius: MeltRadius.xxlAll,
              color: Color(0xFF123456),
              padding: EdgeInsets.all(10),
              bordered: false,
              child: SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      final decoration = _decorationOf(tester, MeltCard);
      expect(decoration.color, const Color(0xFF123456));
      expect(decoration.borderRadius, MeltRadius.xxlAll);
      expect(decoration.border, isNull);
      expect(tester.getSize(find.byType(MeltCard)), const Size(100, 60));
    });

    testWidgets('an empty card still renders', (tester) async {
      await tester.pumpWidget(meltApp(_top(const MeltCard())));
      expect(tester.takeException(), isNull);
      expect(find.byType(MeltCard), findsOneWidget);
    });

    testWidgets('onTap fires, dims while pressed and exposes a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(meltApp(_top(_sampleCard(onTap: () => taps++))));
      expect(_opacityOf(tester, find.byType(MeltCard)), 1);
      expect(
        tester.getSemantics(find.byType(MeltCard)),
        isSemantics(isButton: true, hasTapAction: true),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MeltCard)),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(_opacityOf(tester, find.byType(MeltCard)), 0.85);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 120));
      expect(_opacityOf(tester, find.byType(MeltCard)), 1);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('a card without onTap is not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(meltApp(_top(_sampleCard())));
      expect(
        find.descendant(
          of: find.byType(MeltCard),
          matching: find.byType(AnimatedOpacity),
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(find.text('Weekly digest')),
        isNot(isSemantics(isButton: true)),
      );
      handle.dispose();
    });

    testWidgets('header, content and footer carry the specified padding', (
      tester,
    ) async {
      await tester.pumpWidget(meltApp(_top(_sampleCard())));
      EdgeInsetsGeometry paddingOf(Type type) => tester
          .widget<Padding>(
            find
                .descendant(
                  of: find.byType(type),
                  matching: find.byType(Padding),
                )
                .first,
          )
          .padding;
      expect(
        paddingOf(MeltCardHeader),
        const EdgeInsets.fromLTRB(20, 20, 20, 8),
      );
      expect(
        paddingOf(MeltCardContent),
        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      );
      expect(
        paddingOf(MeltCardFooter),
        const EdgeInsets.fromLTRB(20, 8, 20, 20),
      );
    });

    testWidgets(
      'header stacks children 6dp apart, footer lays them 8dp apart',
      (tester) async {
        await tester.pumpWidget(meltApp(_top(_sampleCard())));
        final title = tester.getRect(find.text('Weekly digest'));
        final description = tester.getRect(
          find.text('Every Monday, in your inbox.'),
        );
        // The gap is 6dp between the two text boxes (line-height padding sits inside them).
        expect(description.top - title.bottom, closeTo(6, 0.01));
        final first = tester.getRect(find.byType(MeltBadge).first);
        final second = tester.getRect(find.byType(MeltBadge).last);
        expect(second.left - first.right, closeTo(8, 0.01));
      },
    );

    testWidgets(
      'title is a heading in the card foreground, description is muted',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(meltApp(_top(_sampleCard())));
        expect(
          tester.getSemantics(find.text('Weekly digest')),
          isSemantics(isHeader: true, label: 'Weekly digest'),
        );
        final title = tester.widget<Text>(find.text('Weekly digest'));
        expect(title.style!.fontSize, 18);
        expect(title.style!.fontWeight, FontWeight.w600);
        expect(title.style!.color, MeltColors.light.cardForeground);
        final description = tester.widget<Text>(
          find.text('Every Monday, in your inbox.'),
        );
        expect(description.style!.color, MeltColors.light.mutedForeground);
        handle.dispose();
      },
    );

    testWidgets('golden: cards', (tester) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_cards',
        [
          GoldenCell('default', _sampleCard()),
          GoldenCell('tappable', _sampleCard(onTap: () {})),
          const GoldenCell(
            'bordered: false, custom radius 28',
            SizedBox(
              width: double.infinity,
              child: MeltCard(
                bordered: false,
                radius: MeltRadius.xxlAll,
                padding: EdgeInsets.all(20),
                child: MeltText('Borderless card with padding 20'),
              ),
            ),
          ),
          const GoldenCell(
            'custom colour',
            SizedBox(
              width: double.infinity,
              child: MeltCard(
                color: Color(0xFFFFF4E3),
                padding: EdgeInsets.all(20),
                child: MeltText('Tinted card', color: Color(0xFF0A0A0A)),
              ),
            ),
          ),
        ],
        size: const Size(420, 640),
        cellWidth: 388,
      );
    });

    testWidgets('golden: cards at text scale 1.3', (tester) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_cards_scale13',
        [
          GoldenCell('default', _sampleCard()),
          GoldenCell('tappable', _sampleCard(onTap: () {})),
        ],
        size: const Size(420, 590),
        cellWidth: 388,
        textScale: 1.3,
      );
    });
  });

  group('PastelCard', () {
    testWidgets('fills with the surface of every tone, light and dark', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        final colors = brightness == Brightness.dark
            ? MeltColors.dark
            : MeltColors.light;
        for (final tone in MeltTone.values) {
          await tester.pumpWidget(
            meltApp(
              _top(
                PastelCard(
                  tone: tone,
                  child: const SizedBox(width: 80, height: 40),
                ),
              ),
              brightness: brightness,
            ),
          );
          final decoration = _decorationOf(tester, PastelCard);
          expect(
            decoration.color,
            colors.toneSurface(tone),
            reason: '$tone / $brightness',
          );
        }
      }
      // The tones are the reference pastels in light mode.
      expect(
        MeltColors.light.toneSurface(MeltTone.lavender),
        MeltColors.light.lavender,
      );
      expect(MeltColors.light.toneSurface(MeltTone.ice), MeltColors.light.ice);
      expect(
        MeltColors.light.toneSurface(MeltTone.blush),
        MeltColors.light.blush,
      );
    });

    testWidgets(
      'has 28dp radius and 20dp padding by default, no pastel outline',
      (tester) async {
        await tester.pumpWidget(
          meltApp(
            _top(const PastelCard(child: SizedBox(width: 80, height: 40))),
          ),
        );
        final decoration = _decorationOf(tester, PastelCard);
        expect(decoration.borderRadius, BorderRadius.circular(MeltRadius.xxl));
        expect(decoration.border, isNull);
        expect(tester.getSize(find.byType(PastelCard)), const Size(120, 80));
      },
    );

    testWidgets('neutral tone keeps a hairline outline against the page', (
      tester,
    ) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const PastelCard(
              tone: MeltTone.neutral,
              child: SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      final border = _decorationOf(tester, PastelCard).border! as Border;
      expect(border.top.color, MeltColors.light.border);
    });

    testWidgets('radius and padding are configurable', (tester) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const PastelCard(
              radius: 12,
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      expect(
        _decorationOf(tester, PastelCard).borderRadius,
        BorderRadius.circular(12),
      );
      expect(tester.getSize(find.byType(PastelCard)), const Size(88, 56));
    });

    testWidgets('onTap fires and dims; semanticLabel names the button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        meltApp(
          _top(
            PastelCard(
              onTap: () => taps++,
              semanticLabel: 'Storage card',
              child: const SizedBox(width: 120, height: 60),
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(PastelCard)),
        isSemantics(isButton: true, hasTapAction: true, label: 'Storage card'),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PastelCard)),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(_opacityOf(tester, find.byType(PastelCard)), 0.85);
      await gesture.up();
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('a static card with a label is a labelled container', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        meltApp(
          _top(
            const PastelCard(
              semanticLabel: 'Summary',
              child: SizedBox(width: 120, height: 60),
            ),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(PastelCard));
      expect(node, isSemantics(label: 'Summary'));
      expect(node, isNot(isSemantics(isButton: true)));
      handle.dispose();
    });

    testWidgets('paints the background behind the child inside the clip', (
      tester,
    ) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const PastelCard(
              background: ColoredBox(
                key: ValueKey('art'),
                color: Color(0x33000000),
              ),
              child: SizedBox(width: 100, height: 50),
            ),
          ),
        ),
      );
      // The art fills the whole card (padding included), not just the content box.
      expect(
        tester.getSize(find.byKey(const ValueKey('art'))),
        tester.getSize(find.byType(PastelCard)),
      );
      expect(tester.getSize(find.byType(PastelCard)), const Size(140, 90));
      expect(
        tester
            .widget<Container>(
              find.descendant(
                of: find.byType(PastelCard),
                matching: find.byType(Container),
              ),
            )
            .clipBehavior,
        Clip.antiAlias,
      );
    });

    testWidgets('golden: every tone, with background and tappable', (
      tester,
    ) async {
      Widget sample(MeltTone tone, {Widget? background, VoidCallback? onTap}) =>
          PastelCard(
            tone: tone,
            background: background,
            onTap: onTap,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                MeltText('Movie night', variant: MeltTextVariant.cardTitle),
                SizedBox(height: 4),
                MeltText(
                  'Friday, 9 pm · 4 going',
                  variant: MeltTextVariant.muted,
                ),
              ],
            ),
          );
      await expectStateSheetGolden(
        tester,
        'surfaces_pastel',
        [
          for (final tone in MeltTone.values)
            GoldenCell(tone.name, sample(tone)),
          GoldenCell('tappable ice', sample(MeltTone.ice, onTap: () {})),
          GoldenCell(
            'with background art',
            sample(
              MeltTone.blush,
              background: const Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.only(right: 20),
                  child: MeltIcon(
                    MeltIcons.heart,
                    size: 56,
                    color: Color(0x33000000),
                  ),
                ),
              ),
            ),
          ),
        ],
        size: const Size(420, 780),
        cellWidth: 388,
      );
    });

    testWidgets('golden: pastel card at text scale 1.3', (tester) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_pastel_scale13',
        [
          for (final tone in [MeltTone.lavender, MeltTone.ice])
            GoldenCell(
              tone.name,
              PastelCard(
                tone: tone,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MeltText('Movie night', variant: MeltTextVariant.cardTitle),
                    SizedBox(height: 4),
                    MeltText(
                      'Friday, 9 pm · 4 going',
                      variant: MeltTextVariant.muted,
                    ),
                  ],
                ),
              ),
            ),
        ],
        size: const Size(420, 320),
        cellWidth: 388,
        textScale: 1.3,
      );
    });
  });

  group('MeltBadge', () {
    ({Color bg, Color fg}) colorsOf(WidgetTester tester) {
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(MeltBadge),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as ShapeDecoration;
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(MeltBadge),
          matching: find.byType(Text),
        ),
      );
      return (bg: decoration.color!, fg: text.style!.color!);
    }

    testWidgets(
      'variants resolve to the Android colour pairs and the ink pill',
      (tester) async {
        for (final brightness in Brightness.values) {
          final c = brightness == Brightness.dark
              ? MeltColors.dark
              : MeltColors.light;
          final expected = <MeltBadgeVariant, ({Color bg, Color fg})>{
            MeltBadgeVariant.primary: (bg: c.primary, fg: c.primaryForeground),
            MeltBadgeVariant.secondary: (
              bg: c.secondary,
              fg: c.secondaryForeground,
            ),
            MeltBadgeVariant.muted: (bg: c.muted, fg: c.mutedForeground),
            MeltBadgeVariant.outline: (
              bg: Colors.transparent,
              fg: c.foreground,
            ),
            MeltBadgeVariant.ink: (bg: c.ink, fg: c.inkForeground),
          };
          for (final entry in expected.entries) {
            await tester.pumpWidget(
              meltApp(
                _top(MeltBadge(text: 'Label', variant: entry.key)),
                brightness: brightness,
              ),
            );
            final actual = colorsOf(tester);
            expect(
              actual.bg,
              entry.value.bg,
              reason: '${entry.key} $brightness bg',
            );
            expect(
              actual.fg,
              entry.value.fg,
              reason: '${entry.key} $brightness fg',
            );
          }
        }
      },
    );

    testWidgets('destructive, success and amber are tinted per theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const MeltBadge(text: 'x', variant: MeltBadgeVariant.destructive),
          ),
        ),
      );
      expect(
        colorsOf(tester).bg,
        MeltColors.light.error.withValues(alpha: 0.18),
      );
      expect(colorsOf(tester).fg, MeltColors.light.errorText);

      await tester.pumpWidget(
        meltApp(
          _top(
            const MeltBadge(text: 'x', variant: MeltBadgeVariant.destructive),
          ),
          brightness: Brightness.dark,
        ),
      );
      expect(
        colorsOf(tester).bg,
        MeltColors.dark.error.withValues(alpha: 0.18),
      );
      expect(colorsOf(tester).fg, MeltColors.dark.errorText);

      await tester.pumpWidget(
        meltApp(
          _top(const MeltBadge(text: 'x', variant: MeltBadgeVariant.success)),
        ),
      );
      expect(colorsOf(tester).bg, MeltPalette.success.withValues(alpha: 0.15));
      await tester.pumpWidget(
        meltApp(
          _top(const MeltBadge(text: 'x', variant: MeltBadgeVariant.amber)),
        ),
      );
      expect(colorsOf(tester).bg, MeltPalette.amber.withValues(alpha: 0.15));
    });

    testWidgets(
      'amber, success and destructive labels stay legible (4.5:1) on their tint',
      (tester) async {
        double contrast(Color a, Color b) {
          final l1 = a.computeLuminance();
          final l2 = b.computeLuminance();
          return (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
              (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
        }

        for (final brightness in Brightness.values) {
          final page = brightness == Brightness.dark
              ? MeltColors.dark.background
              : MeltColors.light.card;
          for (final variant in [
            MeltBadgeVariant.success,
            MeltBadgeVariant.amber,
            MeltBadgeVariant.destructive,
          ]) {
            await tester.pumpWidget(
              meltApp(
                _top(MeltBadge(text: 'x', variant: variant)),
                brightness: brightness,
              ),
            );
            final actual = colorsOf(tester);
            final flattened = Color.alphaBlend(actual.bg, page);
            expect(
              contrast(actual.fg, flattened),
              greaterThanOrEqualTo(4.5),
              reason: '$variant $brightness',
            );
          }
        }
      },
    );

    testWidgets('normal badges are 26dp tall pills, small ones 20dp', (
      tester,
    ) async {
      await tester.pumpWidget(meltApp(_top(const MeltBadge(text: 'Partner'))));
      expect(tester.getSize(find.byType(MeltBadge)).height, 26);
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(MeltBadge),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as ShapeDecoration;
      expect(decoration.shape, isA<StadiumBorder>());

      await tester.pumpWidget(
        meltApp(_top(const MeltBadge(text: 'Partner', small: true))),
      );
      expect(tester.getSize(find.byType(MeltBadge)).height, 20);
    });

    testWidgets('small renders upper-case text but reads as written', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        meltApp(_top(const MeltBadge(text: 'Owner', small: true))),
      );
      expect(find.text('OWNER'), findsOneWidget);
      expect(find.text('Owner'), findsNothing);
      expect(
        tester.getSemantics(find.text('OWNER')),
        isSemantics(label: 'Owner'),
      );
      final style = tester.widget<Text>(find.text('OWNER')).style!;
      expect(style.fontSize, 10);
      handle.dispose();

      await tester.pumpWidget(meltApp(_top(const MeltBadge(text: 'Owner'))));
      expect(find.text('Owner'), findsOneWidget);
      expect(tester.widget<Text>(find.text('Owner')).style!.fontSize, 12);
    });

    testWidgets('outline draws a border, filled variants do not', (
      tester,
    ) async {
      ShapeBorder shape() =>
          (tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: find.byType(MeltBadge),
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as ShapeDecoration)
              .shape;
      await tester.pumpWidget(
        meltApp(
          _top(const MeltBadge(text: 'x', variant: MeltBadgeVariant.outline)),
        ),
      );
      expect((shape() as StadiumBorder).side.color, MeltColors.light.border);
      await tester.pumpWidget(meltApp(_top(const MeltBadge(text: 'x'))));
      expect((shape() as StadiumBorder).side, BorderSide.none);
    });

    testWidgets('leading widget sits before the text', (tester) async {
      await tester.pumpWidget(
        meltApp(
          _top(
            const MeltBadge(
              text: 'Partner',
              leading: MeltIcon(MeltIcons.heart, size: 12),
            ),
          ),
        ),
      );
      expect(
        tester.getCenter(find.byType(MeltIcon)).dx,
        lessThan(tester.getCenter(find.text('Partner')).dx),
      );
      expect(tester.getSize(find.byType(MeltBadge)).height, 26);
    });

    testWidgets(
      'long text is clipped to the available width without overflow',
      (tester) async {
        await tester.pumpWidget(
          meltApp(
            _top(
              const SizedBox(
                width: 70,
                child: Row(
                  children: [
                    Flexible(
                      child: MeltBadge(text: 'A very long badge label indeed'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(MeltBadge)).width,
          lessThanOrEqualTo(70),
        );
      },
    );

    testWidgets('survives text scale 1.3 without growing out of its pill', (
      tester,
    ) async {
      await tester.pumpWidget(
        meltApp(_top(const MeltBadge(text: 'Owner')), textScale: 1.3),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(MeltBadge)).height, 26);
      await tester.pumpWidget(
        meltApp(
          _top(const MeltBadge(text: 'Owner', small: true)),
          textScale: 1.3,
        ),
      );
      expect(tester.getSize(find.byType(MeltBadge)).height, 20);
    });

    testWidgets('golden: every variant, normal and small, with leading', (
      tester,
    ) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_badges',
        [
          for (final variant in MeltBadgeVariant.values)
            GoldenCell(
              variant.name,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  MeltBadge(text: _badgeText(variant), variant: variant),
                  MeltBadge(
                    text: _badgeText(variant),
                    variant: variant,
                    small: true,
                  ),
                ],
              ),
            ),
          const GoldenCell(
            'leading',
            MeltBadge(
              text: 'Partner',
              leading: MeltIcon(
                MeltIcons.heart,
                size: 12,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
        ],
        size: const Size(420, 285),
        cellWidth: 88,
      );
    });

    testWidgets('golden: badges at text scale 1.3', (tester) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_badges_scale13',
        [
          for (final variant in [
            MeltBadgeVariant.primary,
            MeltBadgeVariant.ink,
            MeltBadgeVariant.success,
            MeltBadgeVariant.amber,
          ])
            GoldenCell(
              variant.name,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  MeltBadge(text: _badgeText(variant), variant: variant),
                  MeltBadge(
                    text: _badgeText(variant),
                    variant: variant,
                    small: true,
                  ),
                ],
              ),
            ),
        ],
        size: const Size(420, 290),
        cellWidth: 92,
        textScale: 1.3,
      );
    });
  });

  group('MeltSeparator', () {
    testWidgets('horizontal is exactly one physical pixel at any density', (
      tester,
    ) async {
      for (final ratio in [1.0, 2.0, 3.0, 2.75]) {
        tester.view.physicalSize = Size(420 * ratio, 800 * ratio);
        tester.view.devicePixelRatio = ratio;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(meltApp(_top(const MeltSeparator())));
        final size = tester.getSize(find.byType(MeltSeparator));
        expect(size.height * ratio, closeTo(1, 1e-9), reason: 'dpr $ratio');
        expect(size.width, 420, reason: 'fills the width');
      }
    });

    testWidgets('paints in the border colour', (tester) async {
      await tester.pumpWidget(meltApp(_top(const MeltSeparator())));
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(MeltSeparator),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        MeltColors.light.border,
      );
      await tester.pumpWidget(
        meltApp(_top(const MeltSeparator()), brightness: Brightness.dark),
      );
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(MeltSeparator),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        MeltColors.dark.border,
      );
    });

    testWidgets(
      'vertical is one pixel wide, at least 12dp tall, and stretches',
      (tester) async {
        tester.view.physicalSize = const Size(840, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          meltApp(
            _top(
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [MeltSeparator(axis: Axis.vertical)],
              ),
            ),
          ),
        );
        final loose = tester.getSize(find.byType(MeltSeparator));
        expect(loose.width, 0.5);
        expect(loose.height, greaterThanOrEqualTo(12));

        await tester.pumpWidget(
          meltApp(
            _top(
              const SizedBox(
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [MeltSeparator(axis: Axis.vertical)],
                ),
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byType(MeltSeparator)).height, 48);
      },
    );

    testWidgets('is hidden from accessibility', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        meltApp(
          _top(
            const Column(
              children: [MeltText('above'), MeltSeparator(), MeltText('below')],
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(MeltSeparator),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('SectionLabel', () {
    testWidgets('upper-cases, mutes and uses the section-label style', (
      tester,
    ) async {
      await tester.pumpWidget(meltApp(_top(const SectionLabel('Your groups'))));
      expect(find.text('YOUR GROUPS'), findsOneWidget);
      final text = tester.widget<Text>(find.text('YOUR GROUPS'));
      expect(text.style!.fontSize, 12);
      expect(text.style!.fontWeight, FontWeight.w600);
      expect(text.style!.letterSpacing, 1.2);
      expect(text.style!.color, MeltColors.light.mutedForeground);
      expect(text.maxLines, 1);
    });

    testWidgets('small uses the compact style', (tester) async {
      await tester.pumpWidget(
        meltApp(_top(const SectionLabel('Invitations', small: true))),
      );
      final text = tester.widget<Text>(find.text('INVITATIONS'));
      expect(text.style!.fontSize, 11);
      expect(text.style!.fontWeight, FontWeight.w700);
      expect(text.style!.letterSpacing, 0.8);
    });

    testWidgets('is a heading that reads as written', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(meltApp(_top(const SectionLabel('Your groups'))));
      expect(
        tester.getSemantics(find.byType(SectionLabel)),
        isSemantics(isHeader: true, label: 'Your groups'),
      );
      handle.dispose();
    });

    testWidgets('golden: separators and section labels', (tester) async {
      await expectStateSheetGolden(
        tester,
        'surfaces_separators_labels',
        [
          const GoldenCell('SectionLabel', SectionLabel('Your groups')),
          const GoldenCell(
            'SectionLabel small',
            SectionLabel('Invitations for you', small: true),
          ),
          const GoldenCell(
            'MeltSeparator horizontal',
            Column(
              children: [
                MeltText('above'),
                SizedBox(height: 8),
                MeltSeparator(),
                SizedBox(height: 8),
                MeltText('below'),
              ],
            ),
          ),
          const GoldenCell(
            'MeltSeparator vertical',
            SizedBox(
              height: 28,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  MeltText('One'),
                  MeltSeparator(axis: Axis.vertical),
                  MeltText('Two'),
                  MeltSeparator(axis: Axis.vertical),
                  MeltText('Three'),
                ],
              ),
            ),
          ),
        ],
        size: const Size(420, 300),
        cellWidth: 388,
      );
    });
  });
}

String _badgeText(MeltBadgeVariant variant) => switch (variant) {
  MeltBadgeVariant.ink => '72% Used',
  MeltBadgeVariant.success => 'Active',
  MeltBadgeVariant.amber => 'Expiring',
  MeltBadgeVariant.destructive => 'Failed',
  _ => variant.name[0].toUpperCase() + variant.name.substring(1),
};

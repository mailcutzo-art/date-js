import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:date_js/design_system/components/circle_icon_button.dart';
import 'package:date_js/design_system/components/melt_button.dart';
import 'package:date_js/design_system/components/melt_icon_button.dart';
import 'package:date_js/design_system/icons/melt_icon.dart';
import 'package:date_js/design_system/shapes/melt_shapes.dart';
import 'package:date_js/design_system/tokens/melt_colors.dart';

import '../support/melt_test_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Alignment alignment = Alignment.topLeft,
}) async {
  await tester.pumpWidget(
    meltApp(
      Align(alignment: alignment, child: child),
      brightness: brightness,
      textScale: textScale,
    ),
  );
}

Material _materialOf(WidgetTester tester, Finder owner) =>
    tester.widget<Material>(
      find.descendant(of: owner, matching: find.byType(Material)).first,
    );

double _dimOpacity(WidgetTester tester, Finder owner) => tester
    .widget<Opacity>(
      find.descendant(of: owner, matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  group('MeltButton behaviour', () {
    testWidgets('fires onPressed on tap', (tester) async {
      var taps = 0;
      await _pump(tester, MeltButton(label: 'Save', onPressed: () => taps++));
      await tester.tap(find.text('Save'));
      expect(taps, 1);
    });

    testWidgets('disabled button ignores taps and is dimmed to 50%', (
      tester,
    ) async {
      await _pump(tester, const MeltButton(label: 'Save'));
      await tester.tap(find.text('Save'), warnIfMissed: false);
      expect(_dimOpacity(tester, find.byType(MeltButton)), 0.5);
    });

    testWidgets('enabled button is fully opaque', (tester) async {
      await _pump(tester, MeltButton(label: 'Save', onPressed: () {}));
      expect(_dimOpacity(tester, find.byType(MeltButton)), 1);
    });

    testWidgets(
      'loading blocks taps, dims, hides the label and shows a spinner',
      (tester) async {
        var taps = 0;
        await _pump(
          tester,
          MeltButton(label: 'Save', loading: true, onPressed: () => taps++),
        );
        await tester.tap(find.byType(MeltButton), warnIfMissed: false);
        expect(taps, 0);
        expect(_dimOpacity(tester, find.byType(MeltButton)), 0.5);
        expect(find.byType(MeltButtonSpinner), findsOneWidget);
        final hidden = tester.widget<Opacity>(
          find
              .ancestor(of: find.text('Save'), matching: find.byType(Opacity))
              .first,
        );
        expect(hidden.opacity, 0);
        expect(
          tester.getSize(find.byType(MeltButtonSpinner)),
          const Size(20, 20),
        );
      },
    );

    testWidgets('loading keeps the width of the idle button', (tester) async {
      await _pump(tester, MeltButton(label: 'Continue', onPressed: () {}));
      final idle = tester.getSize(find.byType(MeltButton));
      await _pump(
        tester,
        MeltButton(label: 'Continue', loading: true, onPressed: () {}),
      );
      expect(tester.getSize(find.byType(MeltButton)), idle);
    });

    testWidgets('spinner is a still arc when animations are disabled', (
      tester,
    ) async {
      await _pump(tester, const MeltButton(label: 'Save', loading: true));
      // meltApp disables animations, so nothing keeps scheduling frames.
      await tester.pumpAndSettle();
      expect(find.byType(MeltButtonSpinner), findsOneWidget);
    });

    testWidgets('semantic label overrides the visible label', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        MeltButton(
          label: 'Go',
          semanticLabel: 'Go to settings',
          onPressed: () {},
        ),
      );
      final node = tester.getSemantics(find.byType(MeltButton));
      expect(
        node,
        isSemantics(
          label: 'Go to settings',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Go'), findsNothing);
      handle.dispose();
    });

    testWidgets('semantics expose a disabled button while loading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        MeltButton(label: 'Save', loading: true, onPressed: () {}),
      );
      expect(
        tester.getSemantics(find.byType(MeltButton)),
        isSemantics(
          label: 'Save',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('custom child takes its semantics from the child', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        MeltButton(child: const Text('Custom body'), onPressed: () {}),
      );
      expect(
        tester.getSemantics(find.byType(MeltButton)),
        isSemantics(label: 'Custom body', isButton: true),
      );
      handle.dispose();
    });

    testWidgets('contentColor overrides label and icon colour', (tester) async {
      const custom = Color(0xFF00AA55);
      await _pump(
        tester,
        MeltButton(
          label: 'Save',
          leadingIcon: MeltIcons.check,
          contentColor: custom,
          onPressed: () {},
        ),
      );
      expect(tester.widget<Text>(find.text('Save')).style?.color, isNull);
      final style = DefaultTextStyle.of(tester.element(find.text('Save')))
          .style;
      expect(style.color, custom);
      expect(tester.widget<MeltIcon>(find.byType(MeltIcon)).color, custom);
    });

    testWidgets('leading icon is 16dp with a gap of 8 to the label', (
      tester,
    ) async {
      await _pump(
        tester,
        MeltButton(label: 'Add', leadingIcon: MeltIcons.add, onPressed: () {}),
      );
      expect(tester.getSize(find.byType(MeltIcon)), const Size(16, 16));
      final gap =
          tester.getTopLeft(find.text('Add')).dx -
          tester.getTopRight(find.byType(MeltIcon)).dx;
      expect(gap, closeTo(8, 0.5));
    });

    testWidgets('label is a single line', (tester) async {
      await _pump(
        tester,
        SizedBox(
          width: 120,
          child: MeltButton(
            label: 'A rather long button label that cannot fit',
            onPressed: () {},
            expand: true,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(MeltButton)).width, 120);
      expect(tester.getSize(find.byType(MeltButton)).height, 48);
    });

    testWidgets('needs a label, child or icon, and icon-only needs a label', (
      tester,
    ) async {
      expect(() => MeltButton(onPressed: () {}), throwsAssertionError);
      expect(
        () => MeltButton(leadingIcon: MeltIcons.add, onPressed: () {}),
        throwsAssertionError,
      );
    });

    testWidgets('ripple is tinted per variant', (tester) async {
      const colors = MeltColors.light;
      Color splash(MeltButtonVariant v) {
        return MeltButtonColors.resolve(colors, v).ripple;
      }

      expect(splash(MeltButtonVariant.primary), const Color(0x38FFFFFF));
      expect(
        splash(MeltButtonVariant.destructive),
        colors.error.withValues(alpha: 0.2),
      );
      expect(
        splash(MeltButtonVariant.secondary),
        colors.primary.withValues(alpha: 0.20),
      );
      expect(
        splash(MeltButtonVariant.outline),
        colors.primary.withValues(alpha: 0.20),
      );
      expect(
        splash(MeltButtonVariant.ghost),
        colors.primary.withValues(alpha: 0.20),
      );
      expect(splash(MeltButtonVariant.glass), const Color(0x26FFFFFF));

      await _pump(tester, MeltButton(label: 'Save', onPressed: () {}));
      final inkWell = tester.widget<InkWell>(find.byType(InkWell));
      expect(inkWell.splashColor, splash(MeltButtonVariant.primary));
    });
  });

  group('MeltButton appearance', () {
    final sizes = <MeltButtonSize, double>{
      MeltButtonSize.sm: 36,
      MeltButtonSize.md: 48,
      MeltButtonSize.lg: 56,
    };
    for (final entry in sizes.entries) {
      testWidgets('${entry.key.name} is ${entry.value}dp tall', (tester) async {
        await _pump(
          tester,
          MeltButton(label: 'Save', size: entry.key, onPressed: () {}),
        );
        expect(tester.getSize(find.byType(MeltButton)).height, entry.value);
      });
    }

    testWidgets('horizontal padding follows the size', (tester) async {
      for (final (size, pad) in [
        (MeltButtonSize.sm, 16.0),
        (MeltButtonSize.md, 22.0),
        (MeltButtonSize.lg, 28.0),
      ]) {
        await _pump(
          tester,
          MeltButton(label: 'Save', size: size, onPressed: () {}),
        );
        final inset =
            tester.getTopLeft(find.text('Save')).dx -
            tester.getTopLeft(find.byType(MeltButton)).dx;
        expect(inset, closeTo(pad, 0.6), reason: size.name);
      }
    });

    testWidgets('icon size is a 48dp organic pebble', (tester) async {
      await _pump(
        tester,
        MeltButton(
          size: MeltButtonSize.icon,
          leadingIcon: MeltIcons.add,
          semanticLabel: 'Add',
          variant: MeltButtonVariant.secondary,
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(MeltButton)), const Size(48, 48));
      expect(
        (_materialOf(tester, find.byType(MeltButton)).shape! as MeltShapeBorder)
            .shape,
        MeltShape.organicPebble,
      );
    });

    testWidgets(
      'every variant and size has one shape: a melted capsule, or a pebble for icons',
      (tester) async {
        for (final variant in MeltButtonVariant.values) {
          for (final size in MeltButtonSize.values) {
            final iconOnly = size == MeltButtonSize.icon;
            await _pump(
              tester,
              MeltButton(
                label: iconOnly ? null : 'Save',
                leadingIcon: iconOnly ? MeltIcons.close : null,
                semanticLabel: iconOnly ? 'Close' : null,
                variant: variant,
                size: size,
                onPressed: () {},
              ),
            );
            final shape =
                _materialOf(tester, find.byType(MeltButton)).shape!
                    as MeltShapeBorder;
            expect(
              shape.shape,
              iconOnly ? MeltShape.organicPebble : MeltShape.meltedCapsule,
              reason: '${variant.name} / ${size.name}',
            );
          }
        }
      },
    );

    testWidgets('expand fills the available width', (tester) async {
      await _pump(
        tester,
        SizedBox(
          width: 300,
          child: MeltButton(label: 'Continue', expand: true, onPressed: () {}),
        ),
      );
      expect(tester.getSize(find.byType(MeltButton)).width, 300);
    });

    testWidgets('without expand the button hugs its content', (tester) async {
      await _pump(
        tester,
        SizedBox(
          width: 300,
          child: Align(
            alignment: Alignment.centerLeft,
            child: MeltButton(label: 'Go', onPressed: () {}),
          ),
        ),
      );
      expect(tester.getSize(find.byType(MeltButton)).width, lessThan(120));
    });

    testWidgets('fills and content colours per variant (light)', (
      tester,
    ) async {
      const c = MeltColors.light;
      final expected = <MeltButtonVariant, ({Color? bg, Color fg})>{
        MeltButtonVariant.primary: (bg: c.primary, fg: c.primaryForeground),
        MeltButtonVariant.destructive: (
          bg: Color.alphaBlend(c.error.withValues(alpha: 0.16), c.surface),
          fg: c.errorText,
        ),
        MeltButtonVariant.secondary: (
          bg: c.secondary,
          fg: c.secondaryForeground,
        ),
        MeltButtonVariant.outline: (bg: null, fg: c.foreground),
        MeltButtonVariant.ghost: (bg: null, fg: c.foreground),
        MeltButtonVariant.glass: (bg: c.glassOverlay, fg: c.foreground),
        MeltButtonVariant.ink: (bg: c.ink, fg: c.inkForeground),
        MeltButtonVariant.soft: (bg: meltSoftFill(c), fg: c.foreground),
        MeltButtonVariant.wine: (bg: c.wine, fg: c.onWine),
        MeltButtonVariant.denim: (bg: c.denim, fg: c.onDenim),
      };
      for (final entry in expected.entries) {
        await _pump(
          tester,
          MeltButton(label: 'Save', variant: entry.key, onPressed: () {}),
        );
        final material = _materialOf(tester, find.byType(MeltButton));
        expect(
          material.color,
          entry.value.bg ?? Colors.transparent,
          reason: '${entry.key.name} fill',
        );
        final style = DefaultTextStyle.of(tester.element(find.text('Save')))
            .style;
        expect(style.color, entry.value.fg, reason: '${entry.key.name} text');
      }
    });

    testWidgets('outline and destructive draw a 1dp border, others none', (
      tester,
    ) async {
      await _pump(
        tester,
        MeltButton(
          label: 'Save',
          variant: MeltButtonVariant.outline,
          onPressed: () {},
        ),
      );
      final shape =
          _materialOf(tester, find.byType(MeltButton)).shape! as OutlinedBorder;
      expect(shape.side.width, 1);
      expect(shape.side.color, MeltColors.light.primaryText);

      await _pump(tester, MeltButton(label: 'Save', onPressed: () {}));
      final plain =
          _materialOf(tester, find.byType(MeltButton)).shape! as OutlinedBorder;
      expect(plain.side, BorderSide.none);
    });

    testWidgets('spinner colour per variant', (tester) async {
      const c = MeltColors.light;
      final expected = <MeltButtonVariant, Color>{
        MeltButtonVariant.primary: c.primaryForeground,
        MeltButtonVariant.destructive: c.errorText,
        MeltButtonVariant.glass: c.foreground,
        MeltButtonVariant.ink: c.inkForeground,
        MeltButtonVariant.secondary: c.primaryText,
        MeltButtonVariant.outline: c.primaryText,
        MeltButtonVariant.ghost: c.primaryText,
        MeltButtonVariant.soft: c.primaryText,
        MeltButtonVariant.wine: c.onWine,
        MeltButtonVariant.denim: c.onDenim,
      };
      for (final entry in expected.entries) {
        await _pump(
          tester,
          MeltButton(label: 'Save', variant: entry.key, loading: true),
        );
        expect(
          tester
              .widget<MeltButtonSpinner>(find.byType(MeltButtonSpinner))
              .color,
          entry.value,
          reason: entry.key.name,
        );
      }
    });

    testWidgets('dark theme resolves dark tokens', (tester) async {
      await _pump(
        tester,
        MeltButton(
          label: 'Save',
          variant: MeltButtonVariant.ink,
          onPressed: () {},
        ),
        brightness: Brightness.dark,
      );
      final material = _materialOf(tester, find.byType(MeltButton));
      expect(material.color, MeltColors.dark.ink);
    });

    testWidgets('survives text scale 1.3 in every size and variant', (
      tester,
    ) async {
      useGoldenViewport(tester, size: const Size(360, 900));
      await _pump(
        tester,
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final size in MeltButtonSize.values)
                for (final variant in MeltButtonVariant.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: MeltButton(
                      label: size == MeltButtonSize.icon ? null : 'Continue',
                      leadingIcon: MeltIcons.check,
                      semanticLabel: 'Continue',
                      size: size,
                      variant: variant,
                      onPressed: () {},
                    ),
                  ),
            ],
          ),
        ),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('long label in a narrow expanded button does not overflow', (
      tester,
    ) async {
      await _pump(
        tester,
        SizedBox(
          width: 140,
          child: Row(
            children: [
              Expanded(
                child: MeltButton(
                  label: 'Create a brand new group',
                  size: MeltButtonSize.lg,
                  expand: true,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('lays out in a horizontal list (unbounded width)', (
      tester,
    ) async {
      await _pump(
        tester,
        SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              MeltButton(label: 'One', onPressed: () {}),
              MeltButton(label: 'Two', onPressed: () {}),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('MeltIconButton', () {
    testWidgets('defaults to a 48dp ghost pebble with an 18dp icon', (
      tester,
    ) async {
      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.settings,
          semanticLabel: 'Settings',
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(MeltIconButton)), const Size(48, 48));
      final icon = tester.widget<MeltIcon>(find.byType(MeltIcon));
      expect(icon.size, 18);
      expect(icon.strokeWidth, 1.8);
      expect(icon.color, MeltColors.light.foreground);
      final material = _materialOf(tester, find.byType(MeltIconButton));
      expect(material.color, Colors.transparent);
      expect(
        (material.shape! as MeltShapeBorder).shape,
        MeltShape.organicPebble,
      );
    });

    testWidgets('size, iconSize, strokeWidth and tint are applied', (
      tester,
    ) async {
      const tint = Color(0xFFFF8800);
      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Add',
          size: 32,
          iconSize: 14,
          strokeWidth: 2.4,
          tint: tint,
          variant: MeltButtonVariant.secondary,
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(MeltIconButton)), const Size(32, 32));
      final icon = tester.widget<MeltIcon>(find.byType(MeltIcon));
      expect(icon.size, 14);
      expect(icon.strokeWidth, 2.4);
      expect(icon.color, tint);
    });

    testWidgets('icon takes the variant content colour', (tester) async {
      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Add',
          variant: MeltButtonVariant.primary,
          onPressed: () {},
        ),
      );
      expect(
        tester.widget<MeltIcon>(find.byType(MeltIcon)).color,
        MeltColors.light.primaryForeground,
      );
    });

    testWidgets('taps fire, disabled and loading block them', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Add',
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.byType(MeltIconButton));
      expect(taps, 1);

      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Add',
          loading: true,
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.byType(MeltIconButton), warnIfMissed: false);
      expect(taps, 1);
      expect(find.byType(MeltButtonSpinner), findsOneWidget);

      await _pump(
        tester,
        const MeltIconButton(icon: MeltIcons.add, semanticLabel: 'Add'),
      );
      expect(_dimOpacity(tester, find.byType(MeltIconButton)), 0.5);
    });

    testWidgets('exposes its label as a button', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        MeltIconButton(
          icon: MeltIcons.settings,
          semanticLabel: 'Open settings',
          onPressed: () {},
        ),
      );
      expect(
        tester.getSemantics(find.byType(MeltIconButton)),
        isSemantics(
          label: 'Open settings',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('CircleIconButton', () {
    testWidgets('is a 44dp pebble with a 20dp icon by default', (tester) async {
      await _pump(
        tester,
        CircleIconButton(
          icon: MeltIcons.arrowRight,
          semanticLabel: 'Next',
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(CircleIconButton)), const Size(44, 44));
      expect(tester.getSize(find.byType(MeltIcon)), const Size(20, 20));
      final material = _materialOf(tester, find.byType(CircleIconButton));
      expect(material.color, MeltColors.light.ink);
      expect(
        (material.shape! as MeltShapeBorder).shape,
        MeltShape.organicPebble,
      );
      expect(
        tester.widget<MeltIcon>(find.byType(MeltIcon)).color,
        MeltColors.light.inkForeground,
      );
    });

    testWidgets('tones map to ink / outline / soft', (tester) async {
      const c = MeltColors.light;
      for (final tone in CircleButtonTone.values) {
        await _pump(
          tester,
          CircleIconButton(
            icon: MeltIcons.add,
            semanticLabel: 'Add',
            tone: tone,
            onPressed: () {},
          ),
        );
        final material = _materialOf(tester, find.byType(CircleIconButton));
        switch (tone) {
          case CircleButtonTone.ink:
            expect(material.color, c.ink);
          case CircleButtonTone.outline:
            expect(material.color, Colors.transparent);
            expect(
              (material.shape! as OutlinedBorder).side.color,
              c.primaryText,
            );
          case CircleButtonTone.soft:
            expect(material.color, meltSoftFill(c));
        }
      }
    });

    testWidgets('custom diameter and icon size', (tester) async {
      await _pump(
        tester,
        CircleIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Add',
          diameter: 56,
          iconSize: 26,
          onPressed: () {},
        ),
      );
      expect(tester.getSize(find.byType(CircleIconButton)), const Size(56, 56));
      expect(tester.getSize(find.byType(MeltIcon)), const Size(26, 26));
    });

    testWidgets('badge is pinned to the top-right and does not eat taps', (
      tester,
    ) async {
      var taps = 0;
      await _pump(
        tester,
        Padding(
          padding: const EdgeInsets.all(20),
          child: CircleIconButton(
            icon: MeltIcons.mail,
            semanticLabel: 'Inbox',
            onPressed: () => taps++,
            badge: Container(
              key: const ValueKey('badge'),
              width: 12,
              height: 12,
              color: Colors.red,
            ),
          ),
        ),
      );
      final badge = tester.getRect(find.byKey(const ValueKey('badge')));
      final button = tester.getRect(find.byType(CircleIconButton));
      expect(badge.top, lessThan(button.top + 4));
      expect(badge.right, greaterThan(button.right - 14));
      await tester.tapAt(badge.center);
      expect(taps, 0, reason: 'badge itself is not interactive');
      await tester.tapAt(button.center);
      expect(taps, 1);
    });

    testWidgets(
      'loading shows a spinner in place of the icon and blocks taps',
      (tester) async {
        var taps = 0;
        await _pump(
          tester,
          CircleIconButton(
            icon: MeltIcons.add,
            semanticLabel: 'Add',
            loading: true,
            onPressed: () => taps++,
          ),
        );
        await tester.tap(find.byType(CircleIconButton), warnIfMissed: false);
        expect(taps, 0);
        expect(find.byType(MeltButtonSpinner), findsOneWidget);
        expect(
          tester.getSize(find.byType(MeltButtonSpinner)).width,
          lessThanOrEqualTo(20),
        );
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: find.byType(MeltIcon),
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0,
        );
      },
    );

    testWidgets('disabled is dimmed to 50% and inert', (tester) async {
      await _pump(
        tester,
        const CircleIconButton(icon: MeltIcons.add, semanticLabel: 'Add'),
      );
      expect(_dimOpacity(tester, find.byType(CircleIconButton)), 0.5);
    });

    testWidgets('exposes its label as a button', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        CircleIconButton(
          icon: MeltIcons.add,
          semanticLabel: 'Create group',
          onPressed: () {},
        ),
      );
      expect(
        tester.getSemantics(find.byType(CircleIconButton)),
        isSemantics(label: 'Create group', isButton: true, isEnabled: true),
      );
      handle.dispose();
    });
  });

  group('golden state sheets', () {
    List<GoldenCell> variantRows() => [
      for (final variant in MeltButtonVariant.values)
        GoldenCell(
          variant.name,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MeltButton(label: 'Save', variant: variant, onPressed: () {}),
              const SizedBox(width: 8),
              MeltButton(
                label: 'Add',
                leadingIcon: MeltIcons.add,
                variant: variant,
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              MeltButton(label: 'Off', variant: variant),
              const SizedBox(width: 8),
              MeltButton(
                label: 'Wait',
                variant: variant,
                loading: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
    ];

    List<GoldenCell> sizeRows() => [
      for (final variant in [
        MeltButtonVariant.primary,
        MeltButtonVariant.ink,
        MeltButtonVariant.soft,
        MeltButtonVariant.outline,
      ])
        GoldenCell(
          '${variant.name} sm / md / lg / icon',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MeltButton(
                label: 'Small',
                size: MeltButtonSize.sm,
                variant: variant,
                onPressed: () {},
              ),
              MeltButton(label: 'Medium', variant: variant, onPressed: () {}),
              MeltButton(
                label: 'Large',
                size: MeltButtonSize.lg,
                variant: variant,
                onPressed: () {},
              ),
              MeltButton(
                size: MeltButtonSize.icon,
                leadingIcon: MeltIcons.add,
                semanticLabel: 'Add',
                variant: variant,
                onPressed: () {},
              ),
            ],
          ),
        ),
      GoldenCell(
        'expand (primary lg / ink md / outline sm)',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MeltButton(
              label: 'Continue with Google',
              leadingIcon: MeltIcons.mail,
              size: MeltButtonSize.lg,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 8),
            MeltButton(
              label: 'Create group',
              variant: MeltButtonVariant.ink,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 8),
            MeltButton(
              label: 'Not now',
              variant: MeltButtonVariant.outline,
              size: MeltButtonSize.sm,
              expand: true,
              onPressed: () {},
            ),
            const SizedBox(height: 8),
            MeltButton(
              label: 'Saving',
              variant: MeltButtonVariant.ink,
              expand: true,
              loading: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
      GoldenCell(
        'contentColor / destructive text / long label (ellipsis at 150)',
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MeltButton(
              label: 'Sign out',
              leadingIcon: MeltIcons.signOut,
              variant: MeltButtonVariant.ghost,
              contentColor: MeltColors.light.destructive,
              onPressed: () {},
            ),
            SizedBox(
              width: 150,
              child: MeltButton(
                label: 'A very long label that is cut',
                variant: MeltButtonVariant.secondary,
                expand: true,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ),
    ];

    List<GoldenCell> iconRows() => [
      for (final variant in MeltButtonVariant.values)
        GoldenCell(
          'MeltIconButton ${variant.name}',
          Row(
            children: [
              MeltIconButton(
                icon: MeltIcons.settings,
                semanticLabel: 'Settings',
                variant: variant,
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              MeltIconButton(
                icon: MeltIcons.settings,
                semanticLabel: 'Settings',
                variant: variant,
              ),
              const SizedBox(width: 8),
              MeltIconButton(
                icon: MeltIcons.settings,
                semanticLabel: 'Settings',
                variant: variant,
                loading: true,
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              MeltIconButton(
                icon: MeltIcons.heart,
                semanticLabel: 'Like',
                variant: variant,
                tint: const Color(0xFFE11D48),
                onPressed: () {},
              ),
            ],
          ),
        ),
      for (final tone in CircleButtonTone.values)
        GoldenCell(
          'CircleIconButton ${tone.name} (default / disabled / loading / badge / 56)',
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 8),
            child: Row(
              children: [
                CircleIconButton(
                  icon: MeltIcons.arrowRight,
                  semanticLabel: 'Next',
                  tone: tone,
                  onPressed: () {},
                ),
                const SizedBox(width: 10),
                CircleIconButton(
                  icon: MeltIcons.arrowRight,
                  semanticLabel: 'Next',
                  tone: tone,
                ),
                const SizedBox(width: 10),
                CircleIconButton(
                  icon: MeltIcons.arrowRight,
                  semanticLabel: 'Next',
                  tone: tone,
                  loading: true,
                  onPressed: () {},
                ),
                const SizedBox(width: 10),
                CircleIconButton(
                  icon: MeltIcons.mail,
                  semanticLabel: 'Inbox',
                  tone: tone,
                  onPressed: () {},
                  badge: Builder(
                    builder: (context) => Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: MeltColors.light.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleIconButton(
                  icon: MeltIcons.play,
                  semanticLabel: 'Play',
                  tone: tone,
                  diameter: 56,
                  iconSize: 24,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
    ];

    testWidgets('variants', (tester) async {
      await expectStateSheetGolden(
        tester,
        'buttons_variants',
        variantRows(),
        size: const Size(420, 650),
        cellWidth: 388,
      );
    });

    testWidgets('sizes, expand and content colour', (tester) async {
      await expectStateSheetGolden(
        tester,
        'buttons_sizes',
        sizeRows(),
        size: const Size(420, 680),
        cellWidth: 388,
      );
    });

    testWidgets('icon and circle buttons', (tester) async {
      await expectStateSheetGolden(
        tester,
        'buttons_icon',
        iconRows(),
        size: const Size(420, 880),
        cellWidth: 388,
      );
    });

    testWidgets('variants at text scale 1.3', (tester) async {
      await expectStateSheetGolden(
        tester,
        'buttons_variants_scale13',
        [
          for (final variant in MeltButtonVariant.values)
            GoldenCell(
              variant.name,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MeltButton(label: 'Save', variant: variant, onPressed: () {}),
                  MeltButton(
                    label: 'Add',
                    leadingIcon: MeltIcons.add,
                    size: MeltButtonSize.lg,
                    variant: variant,
                    onPressed: () {},
                  ),
                  MeltButton(
                    label: 'Small',
                    size: MeltButtonSize.sm,
                    variant: variant,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
        ],
        size: const Size(420, 760),
        cellWidth: 388,
        textScale: 1.3,
      );
    });
  });
}

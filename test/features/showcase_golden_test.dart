import 'package:date_js/features/dev/design_showcase_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/melt_test_harness.dart';

/// Renders the design-system showcase in four groups, in both themes: the visual sign-off sheet
/// for the Melt foundation (goldens in `goldens/showcase_*`).
void main() {
  const groups = <String, List<String>>{
    'foundations': ['Colour', 'Typography'],
    'shapes_buttons': ['Melt shapes', 'Motion', 'Buttons', 'Icon buttons'],
    'inputs_cards': ['Inputs', 'Chips and badges', 'Cards'],
    'components': [
      'Avatars and icons',
      'Navigation',
      'Chat',
      'Feedback and overlays',
    ],
  };

  for (final MapEntry(key: name, value: titles) in groups.entries) {
    for (final brightness in Brightness.values) {
      final suffix = brightness == Brightness.dark ? 'dark' : 'light';
      testWidgets('showcase $name $suffix', (tester) async {
        useGoldenViewport(tester, size: const Size(420, 1500));
        final sections = showcaseSections.where(
          (s) => titles.contains(s.title),
        );
        await tester.pumpWidget(
          meltApp(
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in sections) ShowcaseSection(section: s),
                ],
              ),
            ),
            brightness: brightness,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/showcase_${name}_$suffix.png'),
        );
      });
    }
  }

  testWidgets('the full showcase screen builds, scrolls and switches theme', (
    tester,
  ) async {
    await tester.pumpWidget(meltApp(const MeltShowcase()));
    expect(find.text('Melt design system'), findsOneWidget);
    await tester.tap(find.text('Light'));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

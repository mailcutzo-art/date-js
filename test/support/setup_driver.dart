import 'package:date_js/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Drives the 13-step setup in widget tests, one helper per step, so the setup and journey
/// tests read like the flow.
class SetupDriver {
  SetupDriver(this.tester);

  final WidgetTester tester;

  Finder button(String label) => find.widgetWithText(MeltButton, label);

  /// Whether the button labelled [label] is enabled.
  bool enabled(String label) =>
      tester.widget<MeltButton>(button(label)).onPressed != null;

  Future<void> tapText(String text) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// Taps the primary (or any) button [label], checking it is enabled first.
  Future<void> tapButton(String label) async {
    final f = button(label);
    expect(f, findsOneWidget, reason: label);
    expect(enabled(label), isTrue, reason: '$label should be enabled');
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> expectTitle(String title) async {
    expect(find.text(title), findsOneWidget, reason: 'step "$title"');
  }

  Future<void> name(String value) async {
    await expectTitle('What\'s your first name?');
    expect(enabled('Continue'), isFalse);
    await tester.enterText(find.byType(EditableText).first, value);
    await tester.pumpAndSettle();
    await tapButton('Continue');
  }

  /// The birthday is seeded by the test (the date wheel is covered by its own tests).
  Future<void> birthday(int age) async {
    await expectTitle('When\'s your birthday?');
    expect(find.text('You\'re $age'), findsOneWidget);
    await tapButton('Continue');
  }

  Future<void> gender(String label) async {
    await expectTitle('How do you identify?');
    expect(enabled('Continue'), isFalse);
    await tapText(label);
    await tapButton('Continue');
  }

  Future<void> interestedIn(List<String> labels) async {
    await expectTitle('Who would you like to meet?');
    expect(enabled('Continue'), isFalse);
    for (final l in labels) {
      await tapText(l);
    }
    await tapButton('Continue');
  }

  Future<void> lookingFor(String label) async {
    await expectTitle('What are you looking for?');
    expect(enabled('Continue'), isFalse);
    await tapText(label);
    await tapButton('Continue');
  }

  Future<void> ageDistance() async {
    await expectTitle('Age and distance');
    await tapButton('Continue');
  }

  /// Consent first; then [tags] and [visibility], or Skip when [tags] is empty.
  Future<void> desires({
    List<String> tags = const [],
    String visibility = 'Only me',
  }) async {
    await expectTitle('What sparks you?');
    expect(find.text('This is optional.'), findsOneWidget);
    if (tags.isEmpty) {
      await tapButton('Skip for now');
      return;
    }
    await tapButton('Add my desires');
    await expectTitle('Your desires');
    for (final t in tags) {
      await tapText(t);
    }
    await tapText(visibility);
    await tapButton('Continue');
  }

  Future<void> interests(List<String> picks) async {
    await expectTitle('What are you into?');
    expect(button('Pick 3 more'), findsOneWidget);
    expect(enabled('Pick 3 more'), isFalse);
    for (final i in picks) {
      await tapText(i);
    }
    await tapButton('Continue');
  }

  Future<void> photos(int count) async {
    await expectTitle('Add your photos');
    expect(enabled('Continue'), isFalse);
    for (var i = 0; i < count; i++) {
      final add = find.bySemanticsLabel('Add photo').first;
      await tester.ensureVisible(add);
      await tester.tap(add, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();
    }
    expect(find.text('$count of 6 added'), findsOneWidget);
    await tapButton('Continue');
  }

  Future<void> about(String bio) async {
    await expectTitle('Tell people about you');
    expect(enabled('Continue'), isFalse);
    await tester.enterText(find.byType(EditableText).first, bio);
    await tester.pumpAndSettle();
    expect(find.text('${bio.length}/300'), findsOneWidget);
    await tapButton('Continue');
  }

  Future<void> location() async {
    await expectTitle('Where are you?');
    expect(enabled('Continue'), isFalse);
    await tapText('Use my location');
    await tapText('Allow while using the app');
    await tapButton('Continue');
  }

  Future<void> skipVerify() async {
    await expectTitle('Get verified');
    await tapButton('Skip');
  }

  Future<void> done(String name) async {
    await expectTitle('You\'re all set, $name!');
    await tapButton('Start exploring');
  }
}

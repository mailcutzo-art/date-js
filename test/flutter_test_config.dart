import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled fonts so text renders identically in widget and golden tests
/// (flutter_test otherwise substitutes the blocky "Ahem" font for custom families).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const families = {
    'PlusJakartaSans': ['plus_jakarta_sans/PlusJakartaSans.ttf'],
    'BricolageGrotesque': ['bricolage_grotesque/BricolageGrotesque.ttf'],
    'InstrumentSerif': [
      'instrument_serif/InstrumentSerif-Regular.ttf',
      'instrument_serif/InstrumentSerif-Italic.ttf',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }
  await testMain();
}

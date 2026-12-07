import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's preferences store, opened in `bootstrap` and injected with an override. `null`
/// (tests, previews) means the theme choice is kept in memory only.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// The user's theme choice: dark (Melt's primary look, the default), light or follow-system.
class ThemeModeController extends Notifier<ThemeMode> {
  static const String _key = 'melt.themeMode';

  @override
  ThemeMode build() {
    final saved = ref.watch(sharedPreferencesProvider)?.getString(_key);
    return ThemeMode.values.asNameMap()[saved] ?? ThemeMode.dark;
  }

  void set(ThemeMode mode) {
    state = mode;
    ref.read(sharedPreferencesProvider)?.setString(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

import 'package:flutter/material.dart';

import 'melt_colors.dart';
import 'melt_palette.dart';
import 'melt_typography.dart';

/// Theme extension carrying Melt's semantic colours (Royal Mischief).
@immutable
class MeltTheme extends ThemeExtension<MeltTheme> {
  const MeltTheme(this.colors);

  final MeltColors colors;

  @override
  MeltTheme copyWith({MeltColors? colors}) => MeltTheme(colors ?? this.colors);

  /// Colours do not interpolate: the light/dark switch is instantaneous.
  @override
  MeltTheme lerp(ThemeExtension<MeltTheme>? other, double t) {
    if (other is! MeltTheme) return this;
    return t < 0.5 ? this : other;
  }
}

extension MeltThemeContext on BuildContext {
  /// Semantic colour tokens of the active theme.
  MeltColors get colors =>
      Theme.of(this).extension<MeltTheme>()?.colors ?? MeltColors.dark;

  bool get isDarkTheme => colors.isDark;
}

/// Builds the Material `ThemeData` used by stock widgets (pickers, selection, progress)
/// from the Melt tokens; everything else is drawn by design-system components.
abstract final class MeltThemeData {
  static ThemeData get light => _build(MeltColors.light);
  static ThemeData get dark => _build(MeltColors.dark);

  static ThemeData _build(MeltColors c) {
    final scheme = ColorScheme(
      brightness: c.brightness,
      primary: c.primary,
      onPrimary: c.primaryForeground,
      primaryContainer: c.secondary,
      onPrimaryContainer: c.secondaryForeground,
      secondary: c.wine,
      onSecondary: c.onWine,
      secondaryContainer: c.muted,
      onSecondaryContainer: c.mutedForeground,
      tertiary: c.denim,
      onTertiary: c.onDenim,
      error: c.error,
      onError: c.onLightAccent,
      surface: c.surface,
      onSurface: c.cardForeground,
      surfaceContainerHighest: c.surfaceElevated,
      onSurfaceVariant: c.mutedForeground,
      outline: c.border,
      outlineVariant: c.border,
      inverseSurface: c.foreground,
      onInverseSurface: c.background,
      scrim: MeltPalette.dialogBackdrop,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      colorScheme: scheme,
      fontFamily: MeltTypography.fontFamily,
      textTheme: MeltTypography.textTheme(),
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      extensions: <ThemeExtension<dynamic>>[MeltTheme(c)],
      splashFactory: InkRipple.splashFactory,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.3),
        selectionHandleColor: c.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        circularTrackColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    );
  }
}

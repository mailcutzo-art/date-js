import 'package:flutter/material.dart';

import 'melt_palette.dart';

/// Tinted tone of a surface (accent cards, meters).
enum MeltTone { neutral, lavender, ice, blush }

/// Semantic colour roles of the Royal Mischief theme. Screens and components read these (via
/// `context.colors`), never [MeltPalette] or hex values, so a change here re-themes the app.
///
/// Every `on…` role is the text/icon colour for the matching fill and is contrast-checked
/// (WCAG AA, 4.5:1 for body text); the measured ratios are in
/// `design-analysis/melt-design-system.md`.
@immutable
class MeltColors {
  const MeltColors({
    required this.brightness,
    required this.background,
    required this.foreground,
    required this.card,
    required this.cardForeground,
    required this.drawer,
    required this.primary,
    required this.primaryForeground,
    required this.secondary,
    required this.secondaryForeground,
    required this.muted,
    required this.mutedForeground,
    required this.accent,
    required this.accentForeground,
    required this.destructive,
    required this.border,
    required this.input,
    required this.ring,
    required this.glassOverlay,
    required this.glassBorder,
    required this.headerOverlay,
    required this.solidInputBackground,
    required this.solidInputFocusedBorder,
    required this.switchTrackOff,
    required this.outgoingBubble,
    required this.outgoingOverlay,
    required this.signInSheet,
    required this.onboardingSheet,
    required this.ink,
    required this.inkForeground,
    required this.lavender,
    required this.ice,
    required this.blush,
    required this.periwinkle,
    required this.blueGrey,
    required this.chartPink,
    required this.tooltip,
    required this.tooltipForeground,
    required this.surface,
    required this.surfaceElevated,
    required this.textSecondary,
    required this.textMuted,
    required this.primaryDeep,
    required this.primarySoft,
    required this.primaryText,
    required this.wine,
    required this.onWine,
    required this.wineText,
    required this.denim,
    required this.onDenim,
    required this.denimText,
    required this.lilac,
    required this.cream,
    required this.onLightAccent,
    required this.success,
    required this.onSuccess,
    required this.successText,
    required this.warning,
    required this.onWarning,
    required this.warningText,
    required this.error,
    required this.errorText,
  });

  final Brightness brightness;

  // ── Surfaces ────────────────────────────────────────────────────────────────────────────
  final Color background;

  /// Default text and icon colour (= textPrimary).
  final Color foreground;

  /// Cards and sheets (= surface).
  final Color card;
  final Color cardForeground;
  final Color drawer;
  final Color surface;
  final Color surfaceElevated;

  // ── Text ────────────────────────────────────────────────────────────────────────────────
  final Color textSecondary;

  /// Captions and hints. Holds 4.5:1 on background and surface only, not on surfaceElevated:
  /// use [textSecondary] there.
  final Color textMuted;

  // ── Brand ───────────────────────────────────────────────────────────────────────────────
  final Color primary;
  final Color primaryForeground;
  final Color primaryDeep;
  final Color primarySoft;

  /// Purple for text/icons on this theme's surfaces (Lilac on dark, Royal Purple on light).
  final Color primaryText;

  /// Romantic accent: likes, matches, connections.
  final Color wine;
  final Color onWine;

  /// Wine for text/icons on this theme's surfaces.
  final Color wineText;

  /// Discovery accent: browsing, secondary actions.
  final Color denim;
  final Color onDenim;
  final Color denimText;

  /// Sparing highlights and illustrations.
  final Color lilac;
  final Color cream;

  /// Text/icons on Lilac or Cream fills.
  final Color onLightAccent;

  // ── Feedback ────────────────────────────────────────────────────────────────────────────
  final Color success;
  final Color onSuccess;
  final Color successText;
  final Color warning;
  final Color onWarning;
  final Color warningText;

  /// Error fill. No foreground reaches 4.5:1 on it, so it is used for icons, borders and
  /// tints; destructive buttons use an error tint with [errorText].
  final Color error;
  final Color errorText;

  // ── Component roles (kept from the Synk era, re-pointed at the Melt palette) ─────────────
  final Color secondary;
  final Color secondaryForeground;
  final Color muted;
  final Color mutedForeground;
  final Color accent;
  final Color accentForeground;

  /// Destructive text/icons (= errorText).
  final Color destructive;
  final Color border;
  final Color input;
  final Color ring;
  final Color glassOverlay;
  final Color glassBorder;
  final Color headerOverlay;
  final Color solidInputBackground;
  final Color solidInputFocusedBorder;
  final Color switchTrackOff;
  final Color outgoingBubble;
  final Color outgoingOverlay;
  final Color signInSheet;
  final Color onboardingSheet;

  /// Fill of the main call-to-action (Royal Purple in both themes).
  final Color ink;
  final Color inkForeground;
  final Color lavender;
  final Color ice;
  final Color blush;
  final Color periwinkle;
  final Color blueGrey;
  final Color chartPink;
  final Color tooltip;
  final Color tooltipForeground;

  bool get isDark => brightness == Brightness.dark;

  // ── Semantic aliases named in the Melt brief ────────────────────────────────────────────
  Color get textPrimary => foreground;
  Color get primaryAction => primary;
  Color get onPrimaryAction => primaryForeground;
  Color get secondaryAction => surfaceElevated;
  Color get onSecondaryAction => foreground;
  Color get romanticAction => wine;
  Color get onRomanticAction => onWine;
  Color get discoveryAction => denim;
  Color get onDiscoveryAction => onDenim;
  Color get inputBackground => solidInputBackground;
  Color get inputBorder => input;
  Color get inputFocusedBorder => solidInputFocusedBorder;
  Color get navigationBackground => surface;
  Color get selectedItem => primary;
  Color get onSelectedItem => primaryForeground;

  /// Disabled controls are drawn at 50 % opacity of their enabled colours; this is the flat
  /// fill for places that need a solid one.
  Color get disabledAction => surfaceElevated;
  Color get onDisabledAction => textMuted;

  /// Ripple/press tint of list rows (card foreground at 12 %).
  Color get listRipple => cardForeground.withValues(alpha: 0.12);

  /// Background colour of a tinted surface for [tone].
  Color toneSurface(MeltTone tone) => switch (tone) {
    MeltTone.neutral => card,
    MeltTone.lavender => lavender,
    MeltTone.ice => ice,
    MeltTone.blush => blush,
  };

  /// Solid accent that pairs with [toneSurface] (meter fills, rings).
  Color toneAccent(MeltTone tone) => switch (tone) {
    MeltTone.neutral => primary,
    MeltTone.lavender => periwinkle,
    MeltTone.ice => blueGrey,
    MeltTone.blush => chartPink,
  };

  /// Dark is the primary design direction.
  static const MeltColors dark = MeltColors(
    brightness: Brightness.dark,
    background: MeltPalette.inkCharcoal,
    foreground: MeltPalette.textPrimary,
    card: MeltPalette.velvetNight,
    cardForeground: MeltPalette.textPrimary,
    drawer: MeltPalette.velvetNight,
    surface: MeltPalette.velvetNight,
    surfaceElevated: MeltPalette.mutedAubergine,
    textSecondary: MeltPalette.textSecondary,
    textMuted: MeltPalette.textMuted,
    primary: MeltPalette.royalPurple,
    primaryForeground: MeltPalette.textPrimary,
    primaryDeep: MeltPalette.deepPurple,
    primarySoft: MeltPalette.softPurple,
    primaryText: MeltPalette.lilac,
    wine: MeltPalette.wine,
    onWine: MeltPalette.textPrimary,
    wineText: MeltPalette.wineLight,
    denim: MeltPalette.denim,
    onDenim: MeltPalette.white,
    denimText: MeltPalette.denimLight,
    lilac: MeltPalette.lilac,
    cream: MeltPalette.creamSand,
    onLightAccent: MeltPalette.inkCharcoal,
    success: MeltPalette.success,
    onSuccess: MeltPalette.inkCharcoal,
    successText: MeltPalette.success,
    warning: MeltPalette.warning,
    onWarning: MeltPalette.inkCharcoal,
    warningText: MeltPalette.warning,
    error: MeltPalette.error,
    errorText: MeltPalette.errorLight,
    secondary: MeltPalette.mutedAubergine,
    secondaryForeground: MeltPalette.textPrimary,
    muted: MeltPalette.mutedAubergine,
    mutedForeground: MeltPalette.textSecondary,
    accent: MeltPalette.mutedAubergine,
    accentForeground: MeltPalette.textPrimary,
    destructive: MeltPalette.errorLight,
    border: MeltPalette.smokyPurpleGrey,
    input: MeltPalette.smokyPurpleGrey,
    ring: MeltPalette.lilac,
    glassOverlay: Color(0x8C17131F),
    glassBorder: MeltPalette.smokyPurpleGrey,
    headerOverlay: Color(0xA617131F),
    solidInputBackground: MeltPalette.velvetNight,
    solidInputFocusedBorder: MeltPalette.lilac,
    switchTrackOff: MeltPalette.smokyPurpleGrey,
    outgoingBubble: MeltPalette.royalPurple,
    outgoingOverlay: Color(0x1AF2ECF7),
    signInSheet: MeltPalette.velvetNight,
    onboardingSheet: MeltPalette.velvetNight,
    ink: MeltPalette.royalPurple,
    inkForeground: MeltPalette.textPrimary,
    lavender: MeltPalette.darkPurpleTint,
    ice: MeltPalette.darkDenimTint,
    blush: MeltPalette.darkWineTint,
    periwinkle: MeltPalette.lilac,
    blueGrey: MeltPalette.denim,
    chartPink: MeltPalette.wine,
    tooltip: MeltPalette.textPrimary,
    tooltipForeground: MeltPalette.inkCharcoal,
  );

  /// Light mode keeps the brand fills; its neutrals are PROVISIONAL (see [MeltPalette]).
  static const MeltColors light = MeltColors(
    brightness: Brightness.light,
    background: MeltPalette.lightBackground,
    foreground: MeltPalette.inkCharcoal,
    card: MeltPalette.lightSurface,
    cardForeground: MeltPalette.inkCharcoal,
    drawer: MeltPalette.lightSurface,
    surface: MeltPalette.lightSurface,
    surfaceElevated: MeltPalette.lightSurfaceElevated,
    textSecondary: MeltPalette.lightTextSecondary,
    textMuted: MeltPalette.lightTextMuted,
    primary: MeltPalette.royalPurple,
    primaryForeground: MeltPalette.white,
    primaryDeep: MeltPalette.deepPurple,
    primarySoft: MeltPalette.softPurple,
    primaryText: MeltPalette.royalPurple,
    wine: MeltPalette.wine,
    onWine: MeltPalette.white,
    wineText: MeltPalette.wine,
    denim: MeltPalette.denim,
    onDenim: MeltPalette.white,
    denimText: MeltPalette.lightDenimText,
    lilac: MeltPalette.lilac,
    cream: MeltPalette.creamSand,
    onLightAccent: MeltPalette.inkCharcoal,
    success: MeltPalette.success,
    onSuccess: MeltPalette.inkCharcoal,
    successText: MeltPalette.lightSuccessText,
    warning: MeltPalette.warning,
    onWarning: MeltPalette.inkCharcoal,
    warningText: MeltPalette.lightWarningText,
    error: MeltPalette.error,
    errorText: MeltPalette.lightErrorText,
    secondary: MeltPalette.lightSurfaceElevated,
    secondaryForeground: MeltPalette.inkCharcoal,
    muted: MeltPalette.lightSurfaceElevated,
    mutedForeground: MeltPalette.lightTextSecondary,
    accent: MeltPalette.lightSurfaceElevated,
    accentForeground: MeltPalette.inkCharcoal,
    destructive: MeltPalette.lightErrorText,
    border: MeltPalette.lightBorder,
    input: MeltPalette.lightBorder,
    ring: MeltPalette.softPurple,
    glassOverlay: Color(0x8CFFFFFF),
    glassBorder: Color(0xA6DDD3E6),
    headerOverlay: Color(0xD9F7F3FA),
    solidInputBackground: MeltPalette.lightSurface,
    solidInputFocusedBorder: MeltPalette.royalPurple,
    switchTrackOff: MeltPalette.lightBorder,
    outgoingBubble: MeltPalette.royalPurple,
    outgoingOverlay: Color(0x0F17131F),
    signInSheet: MeltPalette.lightSurface,
    onboardingSheet: MeltPalette.lightSurface,
    ink: MeltPalette.royalPurple,
    inkForeground: MeltPalette.white,
    lavender: MeltPalette.lightPurpleTint,
    ice: MeltPalette.lightDenimTint,
    blush: MeltPalette.lightWineTint,
    periwinkle: MeltPalette.softPurple,
    blueGrey: MeltPalette.denim,
    chartPink: MeltPalette.wine,
    tooltip: MeltPalette.inkCharcoal,
    tooltipForeground: MeltPalette.textPrimary,
  );
}

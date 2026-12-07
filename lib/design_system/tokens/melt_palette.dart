import 'package:flutter/painting.dart';

/// Raw colour primitives of the "Royal Mischief" theme. Screens never read these: they read the
/// semantic roles in `MeltColors` (via `context.colors`). Only token and component files may.
abstract final class MeltPalette {
  // ── Approved brand palette (do not change without design sign-off) ─────────────────────────

  static const Color royalPurple = Color(0xFF5B3C88);
  static const Color deepPurple = Color(0xFF4A2F72);
  static const Color softPurple = Color(0xFF7257A6);

  static const Color wine = Color(0xFF93496B);
  static const Color denim = Color(0xFF547699);
  static const Color lilac = Color(0xFFA78BC7);
  static const Color creamSand = Color(0xFFE8DFD2);

  static const Color inkCharcoal = Color(0xFF17131F);
  static const Color velvetNight = Color(0xFF211A2B);
  static const Color mutedAubergine = Color(0xFF2B2238);
  static const Color smokyPurpleGrey = Color(0xFF3A3148);

  static const Color textPrimary = Color(0xFFF2ECF7);
  static const Color textSecondary = Color(0xFFB9ADC8);
  static const Color textMuted = Color(0xFF8E839C);

  static const Color success = Color(0xFF6B9B86);
  static const Color warning = Color(0xFFC28B5C);
  static const Color error = Color(0xFFB85D71);

  // ── Derived foregrounds (contrast-checked, see design-analysis/melt-design-system.md) ──────

  /// Text/icons on Denim: textPrimary only reaches 4.09:1 there, white reaches 4.74:1.
  static const Color white = Color(0xFFFFFFFF);

  /// Wine as text/icon on dark surfaces (7.07:1 on Ink Charcoal; brand Wine is 2.96:1).
  static const Color wineLight = Color(0xFFD58BAD);

  /// Denim as text/icon on dark surfaces (7.92:1; brand Denim is 3.85:1).
  static const Color denimLight = Color(0xFF8DAED0);

  /// Error as text/icon on dark surfaces (7.62:1; brand Error is 4.21:1).
  static const Color errorLight = Color(0xFFE3909F);

  // ── Light theme primitives: PROVISIONAL, not in the approved palette ────────────────────────

  static const Color lightBackground = Color(0xFFF7F3FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEFE8F5);
  static const Color lightBorder = Color(0xFFDDD3E6);
  static const Color lightTextSecondary = Color(0xFF4E4560);
  static const Color lightTextMuted = Color(0xFF6B6080);
  static const Color lightDenimText = Color(0xFF3E5E80);
  static const Color lightErrorText = Color(0xFF9A4458);
  static const Color lightSuccessText = Color(0xFF356A54);
  static const Color lightWarningText = Color(0xFF85521F);

  // Tinted surfaces behind tone cards (accent at low strength over the surface).
  static const Color darkPurpleTint = Color(0xFF2E2340);
  static const Color darkDenimTint = Color(0xFF1F2333);
  static const Color darkWineTint = Color(0xFF2E1D2A);
  static const Color lightPurpleTint = Color(0xFFEEE6F7);
  static const Color lightDenimTint = Color(0xFFE6EDF5);
  static const Color lightWineTint = Color(0xFFF5E6EE);

  // ── Fixed, theme-independent ───────────────────────────────────────────────────────────────

  static const Color skeleton = Color(0x598E839C);
  static const Color storageTrack = Color(0x408E839C);
  static const Color backdrop = Color(0x7317131F);
  static const Color dialogBackdrop = Color(0x9917131F);
  static const Color popoverBackdrop = Color(0x3317131F);

  /// The four colours of the Google "G" (third-party mark, must stay as-is).
  static const Color googleYellow = Color(0xFFFFC107);
  static const Color googleRed = Color(0xFFFF3D00);
  static const Color googleGreen = Color(0xFF4CAF50);
  static const Color googleBlue = Color(0xFF1976D2);

  /// Celebration pieces: brand colours only.
  static const List<Color> confetti = <Color>[
    royalPurple,
    wine,
    denim,
    lilac,
    creamSand,
  ];

  /// Fallback fills behind avatar initials (seven, picked by a hash of the name).
  static const List<Color> avatarFallbacks = <Color>[
    royalPurple,
    wine,
    denim,
    deepPurple,
    softPurple,
    Color(0xFF6E3A57),
    Color(0xFF3F5873),
  ];

  /// "Bauhaus" group-avatar palette, re-keyed to the brand.
  static const List<Color> groupAvatarPalette = <Color>[
    deepPurple,
    wine,
    denim,
    lilac,
    creamSand,
  ];

  // ── Legacy aliases ─────────────────────────────────────────────────────────────────────────
  // The pre-Melt screens still name these. They now resolve to Royal Mischief colours so the
  // whole app re-themes at once; the screen migration (phase 5) replaces each use with a
  // semantic role and then deletes this block.

  static const Color hotMagenta = wine;
  static const Color brandPink = wine;
  static const Color brandPinkText = wineLight;
  static const Color magentaText = wine;
  static const Color flameOrange = denim;
  static const Color electricViolet = softPurple;
  static const Color cream = creamSand;
  static const Color creamDeep = Color(0xFFCFC3B1);
  static const Color nightInk = inkCharcoal;
  static const Color plum = mutedAubergine;
  static const List<Color> waves = <Color>[royalPurple, deepPurple, wine];
  static const Color successText = lightSuccessText;
  static const Color amber = warning;
  static const Color amberLight = warning;
  static const Color amberDark = lightWarningText;
  static const Color youtubeRed = error;
}

/// Parses `#rgb`, `#rrggbb` or `#aarrggbb`; returns null for anything else.
Color? parseHexColor(String? input) {
  if (input == null) return null;
  var hex = input.trim();
  if (!hex.startsWith('#')) return null;
  hex = hex.substring(1);
  if (hex.length == 3) {
    hex = hex.split('').map((c) => '$c$c').join();
  }
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(value);
}

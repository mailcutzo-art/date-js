import 'package:flutter/material.dart';

/// Every text style of the app. Colours are resolved by `MeltText` / the caller, never baked in.
///
/// The first block is the Melt type scale (display … caption). The second block are the
/// component roles that predate it; each now points at a step of the scale.
enum MeltTextVariant {
  // ── Melt type scale ──
  /// 40 bold, Bricolage Grotesque.
  displayLarge,

  /// 32 bold, Bricolage Grotesque.
  displayMedium,

  /// 28 bold, Bricolage Grotesque.
  headlineLarge,

  /// 24 semi-bold, Bricolage Grotesque.
  headlineMedium,

  /// 20 semi-bold, Plus Jakarta Sans.
  titleLarge,

  /// 18 semi-bold.
  titleMedium,
  bodyLarge,
  bodyMedium,
  bodySmall,
  button,

  /// 12 medium.
  caption,

  /// Instrument Serif: onboarding headlines, match moments, short romantic lines. Never for
  /// controls or long paragraphs.
  romantic,

  // ── Component roles ──
  h1,
  h2,
  h3,
  p,
  large,
  small,
  lead,
  muted,
  buttonDefault,
  buttonSmall,
  buttonLarge,
  cardTitle,
  cardDescription,
  drawerTitle,
  dialogTitle,
  popoverTitle,
  description,
  badge,
  badgeSmall,
  listTitle,
  listDescription,
  toastTitle,
  toastDescription,
  input,
  sectionLabel,
  sectionLabelSmall,
  display,
  statXl,
  statLg,
  statUnit,
  tab,

  /// Large serif headline (welcome slides, paywall, match).
  poster,

  /// Brand line for names on cards and poster sub-lines.
  posterSmall,

  /// Serif for profile prompts and one-line bios.
  bio,
  bioSmall,
}

abstract final class MeltTypography {
  /// Interface face: controls, forms, chat, descriptions (variable font, SIL OFL).
  static const String fontFamily = 'PlusJakartaSans';

  /// Brand headings and expressive titles (variable font, SIL OFL).
  static const String brandFamily = 'BricolageGrotesque';

  /// Romantic statements (SIL OFL).
  static const String serifFamily = 'InstrumentSerif';

  static const FontWeight _regular = FontWeight.w400;
  static const FontWeight _medium = FontWeight.w500;
  static const FontWeight _semi = FontWeight.w600;
  static const FontWeight _bold = FontWeight.w700;

  static TextStyle _s(
    double size,
    FontWeight weight, {
    double? lineHeight,
    double letterSpacing = 0,
    String family = fontFamily,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    height: lineHeight == null ? null : lineHeight / size,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // The scale.
  static final TextStyle _displayLarge = _s(
    40,
    _bold,
    lineHeight: 44,
    letterSpacing: -1.2,
    family: brandFamily,
  );
  static final TextStyle _displayMedium = _s(
    32,
    _bold,
    lineHeight: 36,
    letterSpacing: -0.9,
    family: brandFamily,
  );
  static final TextStyle _headlineLarge = _s(
    28,
    _bold,
    lineHeight: 34,
    letterSpacing: -0.6,
    family: brandFamily,
  );
  static final TextStyle _headlineMedium = _s(
    24,
    _semi,
    lineHeight: 30,
    letterSpacing: -0.4,
    family: brandFamily,
  );
  static final TextStyle _titleLarge = _s(
    20,
    _semi,
    lineHeight: 28,
    letterSpacing: -0.2,
  );
  static final TextStyle _titleMedium = _s(
    18,
    _semi,
    lineHeight: 26,
    letterSpacing: -0.1,
  );
  static final TextStyle _bodyLarge = _s(16, _regular, lineHeight: 24);
  static final TextStyle _bodyMedium = _s(14, _regular, lineHeight: 20);
  static final TextStyle _bodySmall = _s(
    12,
    _regular,
    lineHeight: 16,
    letterSpacing: 0.1,
  );
  static final TextStyle _button = _s(16, _semi, lineHeight: 20);
  static final TextStyle _caption = _s(
    12,
    _medium,
    lineHeight: 16,
    letterSpacing: 0.2,
  );
  static final TextStyle _romantic = _s(
    34,
    _regular,
    lineHeight: 38,
    family: serifFamily,
  );

  static final Map<MeltTextVariant, TextStyle> _styles = {
    MeltTextVariant.displayLarge: _displayLarge,
    MeltTextVariant.displayMedium: _displayMedium,
    MeltTextVariant.headlineLarge: _headlineLarge,
    MeltTextVariant.headlineMedium: _headlineMedium,
    MeltTextVariant.titleLarge: _titleLarge,
    MeltTextVariant.titleMedium: _titleMedium,
    MeltTextVariant.bodyLarge: _bodyLarge,
    MeltTextVariant.bodyMedium: _bodyMedium,
    MeltTextVariant.bodySmall: _bodySmall,
    MeltTextVariant.button: _button,
    MeltTextVariant.caption: _caption,
    MeltTextVariant.romantic: _romantic,
    // Roles -> scale.
    MeltTextVariant.h1: _headlineLarge,
    MeltTextVariant.h2: _headlineMedium,
    MeltTextVariant.h3: _titleLarge,
    MeltTextVariant.p: _bodyLarge,
    MeltTextVariant.large: _titleMedium.copyWith(fontWeight: _medium),
    MeltTextVariant.small: _bodyMedium.copyWith(fontWeight: _medium),
    MeltTextVariant.lead: _s(20, _regular, lineHeight: 30),
    MeltTextVariant.muted: _bodyMedium,
    MeltTextVariant.buttonDefault: _button,
    MeltTextVariant.buttonSmall: _s(14, _semi, lineHeight: 18),
    MeltTextVariant.buttonLarge: _button,
    MeltTextVariant.cardTitle: _titleMedium,
    MeltTextVariant.cardDescription: _bodyMedium,
    MeltTextVariant.drawerTitle: _titleMedium,
    MeltTextVariant.dialogTitle: _s(
      22,
      _semi,
      lineHeight: 28,
      letterSpacing: -0.3,
      family: brandFamily,
    ),
    MeltTextVariant.popoverTitle: _s(16, _semi, lineHeight: 22),
    MeltTextVariant.description: _bodyMedium,
    MeltTextVariant.badge: _s(12, _semi, lineHeight: 16, letterSpacing: 0.2),
    MeltTextVariant.badgeSmall: _s(
      10,
      _bold,
      lineHeight: 14,
      letterSpacing: 0.3,
    ),
    MeltTextVariant.listTitle: _s(15, _semi, lineHeight: 20),
    MeltTextVariant.listDescription: _bodySmall,
    MeltTextVariant.toastTitle: _s(14, _semi, lineHeight: 20),
    MeltTextVariant.toastDescription: _s(13, _regular, lineHeight: 18),
    MeltTextVariant.input: _bodyLarge,
    MeltTextVariant.sectionLabel: _s(
      12,
      _semi,
      lineHeight: 16,
      letterSpacing: 1.2,
    ),
    MeltTextVariant.sectionLabelSmall: _s(
      11,
      _bold,
      lineHeight: 14,
      letterSpacing: 0.8,
    ),
    MeltTextVariant.display: _displayMedium,
    MeltTextVariant.statXl: _s(
      44,
      _bold,
      lineHeight: 48,
      letterSpacing: -1.2,
      family: brandFamily,
    ),
    MeltTextVariant.statLg: _s(
      28,
      _bold,
      lineHeight: 32,
      letterSpacing: -0.6,
      family: brandFamily,
    ),
    MeltTextVariant.statUnit: _s(14, _medium, lineHeight: 20),
    MeltTextVariant.tab: _s(14, _semi, lineHeight: 20),
    MeltTextVariant.poster: _s(
      46,
      _regular,
      lineHeight: 46,
      letterSpacing: -0.5,
      family: serifFamily,
    ),
    MeltTextVariant.posterSmall: _s(
      24,
      _bold,
      lineHeight: 28,
      letterSpacing: -0.4,
      family: brandFamily,
    ),
    MeltTextVariant.bio: _s(22, _regular, lineHeight: 28, family: serifFamily),
    MeltTextVariant.bioSmall: _s(
      17,
      _regular,
      lineHeight: 22,
      family: serifFamily,
    ),
  };

  static TextStyle of(MeltTextVariant variant) => _styles[variant]!;

  /// Style for the emphasised words of a mixed-weight headline ("Your **Groups**").
  static TextStyle displayEmphasis() =>
      of(MeltTextVariant.display).copyWith(fontWeight: FontWeight.w800);

  /// Material text theme built from the scale, for stock widgets.
  static TextTheme textTheme() => TextTheme(
    displayLarge: _displayLarge,
    displayMedium: _displayMedium,
    headlineLarge: _headlineLarge,
    headlineMedium: _headlineMedium,
    titleLarge: _titleLarge,
    titleMedium: _titleMedium,
    titleSmall: of(MeltTextVariant.listTitle),
    bodyLarge: _bodyLarge,
    bodyMedium: _bodyMedium,
    bodySmall: _bodySmall,
    labelLarge: _button,
    labelMedium: _caption,
    labelSmall: of(MeltTextVariant.badgeSmall),
  );
}

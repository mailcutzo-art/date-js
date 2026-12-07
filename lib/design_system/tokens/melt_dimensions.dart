import 'package:flutter/widgets.dart';

/// Component sizes, borders and elevation of the Melt design system.
abstract final class MeltSize {
  /// Primary (CTA) button height.
  static const double buttonPrimary = 56;

  /// Secondary / standard button height.
  static const double buttonSecondary = 48;

  /// Compact button height (drawn smaller; its touch area is still [touchTarget]).
  static const double buttonCompact = 36;

  /// Minimum interactive area of anything tappable.
  static const double touchTarget = 48;

  static const double input = 54;
  static const double iconSmall = 18;
  static const double icon = 24;
  static const double iconLarge = 30;

  /// Organic icon buttons (pebble / blob / spark / squircle).
  static const double iconButton = 48;
  static const double iconButtonLarge = 64;

  /// Bottom navigation bar height (excluding the safe area).
  static const double navBar = 64;
}

/// Border widths.
abstract final class MeltBorder {
  static const double hairline = 1;
  static const double focus = 1.5;

  /// Selected organic controls (chips, choice cards).
  static const double selected = 2;
}

/// Matte elevation: Melt avoids heavy shadows, so depth comes from surface steps
/// (background → surface → surfaceElevated). These are the only two shadows in the system.
abstract final class MeltElevation {
  /// Floating controls over photos (action buttons on a profile card).
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x3317131F), blurRadius: 12, offset: Offset(0, 4)),
  ];

  /// Sheets and dialogs.
  static const List<BoxShadow> overlay = [
    BoxShadow(color: Color(0x4D17131F), blurRadius: 24, offset: Offset(0, 8)),
  ];
}

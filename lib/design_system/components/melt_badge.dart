import 'package:flutter/material.dart';

import '../tokens/melt_colors.dart';
import '../tokens/melt_theme.dart';
import '../tokens/melt_typography.dart';
import 'melt_text.dart';

/// Colourways of [MeltBadge].
///
/// [primary] .. [destructive] port the Android `BadgeVariant`; [ink] is the black pill of the
/// refreshed UI ("72% Used"); [success] and [amber] are tinted status pills.
enum MeltBadgeVariant {
  primary,
  secondary,
  muted,
  outline,
  destructive,
  ink,
  success,
  amber,
}

/// Pill badge (`MeltBadge`). Normal badges are 26dp tall; [small] badges are 20dp tall and
/// render their text upper-cased ("Owner" shows as "OWNER"). Screen readers still read the text
/// as given.
class MeltBadge extends StatelessWidget {
  const MeltBadge({
    super.key,
    required this.text,
    this.variant = MeltBadgeVariant.primary,
    this.small = false,
    this.leading,
  });

  final String text;
  final MeltBadgeVariant variant;
  final bool small;

  /// Optional widget before the text (typically a 10-12dp icon).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scheme = _resolve(colors, variant);
    final style = small
        ? MeltTypography.of(MeltTextVariant.badgeSmall)
        : MeltTypography.of(MeltTextVariant.badge);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.background,
        shape: StadiumBorder(
          side: scheme.border == null
              ? BorderSide.none
              : BorderSide(color: scheme.border!),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: small ? 6 : 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: small ? 20 : 26),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              ?leading,
              Flexible(
                child: MeltText(
                  small ? text.toUpperCase() : text,
                  style: style,
                  color: scheme.foreground,
                  maxLines: 1,
                  semanticsLabel: text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static ({Color background, Color foreground, Color? border}) _resolve(
    MeltColors c,
    MeltBadgeVariant variant,
  ) {
    switch (variant) {
      case MeltBadgeVariant.primary:
        return (
          background: c.primary,
          foreground: c.primaryForeground,
          border: null,
        );
      case MeltBadgeVariant.secondary:
        return (
          background: c.secondary,
          foreground: c.secondaryForeground,
          border: null,
        );
      case MeltBadgeVariant.muted:
        return (
          background: c.muted,
          foreground: c.mutedForeground,
          border: null,
        );
      case MeltBadgeVariant.outline:
        return (
          background: Colors.transparent,
          foreground: c.foreground,
          border: c.border,
        );
      case MeltBadgeVariant.destructive:
        // Error tint with error text (no foreground reaches 4.5:1 on the solid Error fill).
        return (
          background: c.error.withValues(alpha: 0.18),
          foreground: c.errorText,
          border: null,
        );
      case MeltBadgeVariant.ink:
        return (background: c.ink, foreground: c.inkForeground, border: null);
      case MeltBadgeVariant.success:
        return (
          background: c.success.withValues(alpha: 0.15),
          foreground: c.successText,
          border: null,
        );
      case MeltBadgeVariant.amber:
        return (
          background: c.warning.withValues(alpha: 0.15),
          foreground: c.warningText,
          border: null,
        );
    }
  }
}

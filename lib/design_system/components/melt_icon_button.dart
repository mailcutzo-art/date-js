import 'package:flutter/material.dart';

import '../icons/melt_icon.dart';
import '../shapes/melt_shapes.dart';
import '../tokens/melt_dimensions.dart';
import '../tokens/melt_theme.dart';
import 'melt_button.dart';

/// Organic icon-only button (pebble by default). Ghost by default; the icon takes the variant's content colour
/// unless [tint] is given. [semanticLabel] is required because there is no visible text.
///
/// Disabled (`onPressed == null`) and [loading] buttons are dimmed to 50 % and ignore taps.
class MeltIconButton extends StatelessWidget {
  const MeltIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.variant = MeltButtonVariant.ghost,
    this.size = MeltSize.iconButton,
    this.iconSize = 18,
    this.strokeWidth = kDefaultIconStroke,
    this.tint,
    this.loading = false,
    this.shape = MeltShape.organicPebble,
  });

  /// Organic silhouette: pebble (default), soft blob, abstract spark or asymmetric squircle.
  final MeltShape shape;

  final MeltIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final MeltButtonVariant variant;

  /// Width and height of the button.
  final double size;
  final double iconSize;
  final double strokeWidth;

  /// Overrides the icon colour.
  final Color? tint;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final palette = MeltButtonColors.resolve(context.colors, variant);
    return MeltButtonChrome(
      variant: variant,
      shape: shape,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      onPressed: onPressed,
      loading: loading,
      semanticLabel: semanticLabel,
      spinnerSize: (size * 0.5).clamp(12.0, 20.0),
      child: MeltIcon(
        icon,
        size: iconSize,
        strokeWidth: strokeWidth,
        color: tint ?? palette.foreground,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../icons/melt_icon.dart';
import '../shapes/melt_shapes.dart';
import '../tokens/melt_theme.dart';
import 'melt_button.dart';

/// Tone of a [CircleIconButton].
enum CircleButtonTone {
  /// Near-black fill with a light icon (the reference's black circle buttons).
  ink,

  /// Transparent with a thin border.
  outline,

  /// Muted / off-white fill.
  soft,
}

/// 44dp organic (pebble by default) icon button. An optional [badge] (a dot, a count pill ...) is
/// pinned to the top-right corner and may overflow the circle. A [loading] button shows a small
/// spinner instead of the icon; disabled and loading buttons are dimmed to 50 % and ignore taps.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.tone = CircleButtonTone.ink,
    this.diameter = 44,
    this.iconSize = 20,
    this.badge,
    this.loading = false,
    this.shape = MeltShape.organicPebble,
  });

  /// Organic silhouette: pebble (default), soft blob, abstract spark or asymmetric squircle.
  final MeltShape shape;

  final MeltIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final CircleButtonTone tone;
  final double diameter;
  final double iconSize;

  /// Overlay pinned to the top-right (top-left in RTL). Not interactive.
  final Widget? badge;
  final bool loading;

  MeltButtonVariant get _variant => switch (tone) {
    CircleButtonTone.ink => MeltButtonVariant.ink,
    CircleButtonTone.outline => MeltButtonVariant.outline,
    CircleButtonTone.soft => MeltButtonVariant.soft,
  };

  @override
  Widget build(BuildContext context) {
    final palette = MeltButtonColors.resolve(context.colors, _variant);
    final button = MeltButtonChrome(
      variant: _variant,
      shape: shape,
      constraints: BoxConstraints.tightFor(width: diameter, height: diameter),
      onPressed: onPressed,
      loading: loading,
      semanticLabel: semanticLabel,
      spinnerSize: (diameter * 0.4).clamp(12.0, 20.0),
      child: MeltIcon(icon, size: iconSize, color: palette.foreground),
    );
    if (badge == null) return button;
    // The badge is a sibling of the button (not inside its tap area or its semantics node);
    // fold a count into [semanticLabel] when it matters to screen-reader users.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        PositionedDirectional(
          top: -2,
          end: -2,
          child: IgnorePointer(child: badge),
        ),
      ],
    );
  }
}

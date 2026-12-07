import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../foundation/tap_target.dart';
import '../shapes/melt_shapes.dart';
import '../tokens/melt_dimensions.dart';
import '../tokens/melt_motion.dart';
import '../icons/melt_icon.dart';
import '../tokens/melt_colors.dart';
import '../tokens/melt_theme.dart';
import '../tokens/melt_typography.dart';

/// Visual variants of [MeltButton] (the six Android variants plus the pill `ink` / `soft`
/// variants of the refreshed UI).
enum MeltButtonVariant {
  primary,
  destructive,
  secondary,
  outline,
  ghost,
  glass,

  /// Near-black full pill with light text (the reference's black button).
  ink,

  /// Quiet elevated-surface fill with foreground text.
  soft,

  /// Romantic accent (likes, matches, connections).
  wine,

  /// Discovery accent (browse, secondary actions).
  denim,
}

/// Height and horizontal padding presets: sm (compact) 36/16, md (secondary) 48/22, lg (primary)
/// 56/28, icon 48x48 pebble. Every size keeps a 48x48 touch area.
enum MeltButtonSize {
  sm(height: MeltSize.buttonCompact, horizontalPadding: 16),
  md(height: MeltSize.buttonSecondary, horizontalPadding: 22),
  lg(height: MeltSize.buttonPrimary, horizontalPadding: 28),
  icon(height: MeltSize.iconButton, horizontalPadding: 0);

  const MeltButtonSize({required this.height, required this.horizontalPadding});

  final double height;
  final double horizontalPadding;
}

/// Fill of the quiet "soft" surfaces (the `soft` button, unselected pill tabs): `muted` with a
/// touch of the foreground so the shape stays visible on the page background, where plain
/// `muted` (0xFFF5F5F5 on 0xFFFAFAFA) nearly disappears.
Color meltSoftFill(MeltColors c) =>
    Color.alphaBlend(c.foreground.withValues(alpha: 0.04), c.muted);

/// Resolved colours of a [MeltButtonVariant] (fill, content, border, ripple and spinner).
@immutable
class MeltButtonColors {
  const MeltButtonColors({
    required this.background,
    required this.foreground,
    required this.ripple,
    required this.spinner,
    this.border,
  });

  /// Fill colour, `null` for transparent variants.
  final Color? background;
  final Color foreground;

  /// Border colour (outline only), `null` for no border.
  final Color? border;
  final Color ripple;
  final Color spinner;

  static const Color _white22 = Color(0x38FFFFFF);
  static const Color _white15 = Color(0x26FFFFFF);

  static MeltButtonColors resolve(MeltColors c, MeltButtonVariant variant) {
    final primaryRipple = c.primary.withValues(alpha: 0.20);
    // The dark primary (0xFFA3004C) is nearly invisible as a thin spinner on a dark surface.
    final accentSpinner = c.primaryText;
    return switch (variant) {
      MeltButtonVariant.primary => MeltButtonColors(
        background: c.primary,
        foreground: c.primaryForeground,
        ripple: _white22,
        spinner: c.primaryForeground,
      ),
      // No foreground reaches 4.5:1 on the Error fill, so destructive is an error tint with
      // error text and an error outline.
      MeltButtonVariant.destructive => MeltButtonColors(
        background: Color.alphaBlend(
          c.error.withValues(alpha: 0.16),
          c.surface,
        ),
        border: c.error,
        foreground: c.errorText,
        ripple: c.error.withValues(alpha: 0.2),
        spinner: c.errorText,
      ),
      MeltButtonVariant.secondary => MeltButtonColors(
        background: c.secondary,
        foreground: c.secondaryForeground,
        ripple: primaryRipple,
        spinner: accentSpinner,
      ),
      MeltButtonVariant.outline => MeltButtonColors(
        background: null,
        border: c.primaryText,
        foreground: c.foreground,
        ripple: primaryRipple,
        spinner: accentSpinner,
      ),
      MeltButtonVariant.ghost => MeltButtonColors(
        background: null,
        foreground: c.foreground,
        ripple: primaryRipple,
        spinner: accentSpinner,
      ),
      MeltButtonVariant.glass => MeltButtonColors(
        background: c.glassOverlay,
        foreground: c.foreground,
        ripple: _white15,
        spinner: c.foreground,
      ),
      MeltButtonVariant.ink => MeltButtonColors(
        background: c.ink,
        foreground: c.inkForeground,
        ripple: c.inkForeground.withValues(alpha: 0.18),
        spinner: c.inkForeground,
      ),
      MeltButtonVariant.soft => MeltButtonColors(
        background: meltSoftFill(c),
        foreground: c.foreground,
        ripple: primaryRipple,
        spinner: accentSpinner,
      ),
      MeltButtonVariant.wine => MeltButtonColors(
        background: c.wine,
        foreground: c.onWine,
        ripple: c.onWine.withValues(alpha: 0.18),
        spinner: c.onWine,
      ),
      MeltButtonVariant.denim => MeltButtonColors(
        background: c.denim,
        foreground: c.onDenim,
        ripple: c.onDenim.withValues(alpha: 0.18),
        spinner: c.onDenim,
      ),
    };
  }
}

/// A button. Pass a [label] (optionally with a [leadingIcon]) or a custom [child].
///
/// Disabled (`onPressed == null`) and [loading] buttons are drawn at 50 % opacity and ignore
/// taps; while loading the content stays laid out (so the width does not jump) but is hidden
/// behind a 20dp spinner. [semanticLabel] replaces [label] for accessibility.
///
/// With [expand] the button fills the available width, so it needs a bounded-width parent.
class MeltButton extends StatelessWidget {
  const MeltButton({
    super.key,
    this.label,
    this.child,
    this.leadingIcon,
    this.trailingIcon,
    this.shape,
    this.variant = MeltButtonVariant.primary,
    this.size = MeltButtonSize.md,
    this.onPressed,
    this.loading = false,
    this.expand = false,
    this.contentColor,
    this.semanticLabel,
  }) : assert(
         label != null || child != null || leadingIcon != null,
         'MeltButton needs a label, a child or a leadingIcon',
       ),
       assert(
         label != null || child != null || semanticLabel != null,
         'An icon-only MeltButton needs a semanticLabel',
       );

  final String? label;

  /// Custom content; wins over [label] when both are given.
  final Widget? child;
  final MeltIcons? leadingIcon;
  final MeltIcons? trailingIcon;

  /// Silhouette; defaults to [MeltShape.meltedCapsule] (or [MeltShape.organicPebble] for the
  /// icon size).
  final MeltShape? shape;
  final MeltButtonVariant variant;
  final MeltButtonSize size;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expand;

  /// Overrides the colour of the label, the icon and a custom [child].
  final Color? contentColor;
  final String? semanticLabel;

  bool get _isCircle => size == MeltButtonSize.icon;

  /// Default silhouette: a melted capsule, or an organic pebble for icon buttons. Variants
  /// only differ in colour, so neighbouring buttons always read as one family.
  static MeltShape shapeFor(bool circle) =>
      circle ? MeltShape.organicPebble : MeltShape.meltedCapsule;

  TextStyle _textStyle() => MeltTypography.of(switch (size) {
    MeltButtonSize.sm => MeltTextVariant.buttonSmall,
    MeltButtonSize.lg => MeltTextVariant.buttonLarge,
    MeltButtonSize.md || MeltButtonSize.icon => MeltTextVariant.buttonDefault,
  });

  @override
  Widget build(BuildContext context) {
    final palette = MeltButtonColors.resolve(context.colors, variant);
    final fg = contentColor ?? palette.foreground;
    final text = label;
    final iconOnly = leadingIcon != null && text == null && child == null;

    final Widget body;
    if (child != null) {
      body = child!;
    } else {
      body = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leadingIcon != null)
            MeltIcon(
              leadingIcon!,
              size: iconOnly ? MeltIconSize.base : MeltIconSize.md,
              color: fg,
            ),
          if (leadingIcon != null && text != null) const SizedBox(width: 8),
          if (text != null)
            Flexible(
              child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 8),
            MeltIcon(trailingIcon!, size: MeltIconSize.md, color: fg),
          ],
        ],
      );
    }

    // A loose `Flexible` inside a `mainAxisSize.min` Row lets the label ellipsize when the
    // width is bounded and simply hug the text when it is not (plain Row, horizontal list).
    final content = DefaultTextStyle(
      style: _textStyle().copyWith(color: fg),
      textAlign: TextAlign.center,
      child: IconTheme(
        data: IconThemeData(color: fg, size: MeltIconSize.md),
        child: body,
      ),
    );

    return MeltButtonChrome(
      variant: variant,
      shape: shape ?? shapeFor(_isCircle),
      constraints: _isCircle
          ? BoxConstraints.tightFor(width: size.height, height: size.height)
          : BoxConstraints(
              minHeight: size.height,
              minWidth: expand ? double.infinity : 0,
            ),
      padding: EdgeInsets.symmetric(horizontal: size.horizontalPadding),
      onPressed: onPressed,
      loading: loading,
      semanticLabel: semanticLabel ?? label,
      child: content,
    );
  }
}

/// Shared chrome of the button family ([MeltButton], `MeltIconButton`, `CircleIconButton`):
/// fill, border, shape clip, ink ripple, 50 % dimming when disabled or loading, the spinner
/// overlay and the button semantics.
///
/// Pressing squeezes the button slightly and morphs its organic outline (both skipped when the
/// platform asks for reduced motion).
///
/// Internal building block: screens should use the concrete buttons.
class MeltButtonChrome extends StatefulWidget {
  const MeltButtonChrome({
    super.key,
    required this.variant,
    required this.shape,
    required this.child,
    required this.onPressed,
    this.loading = false,
    this.semanticLabel,
    this.constraints = const BoxConstraints(),
    this.padding = EdgeInsets.zero,
    this.spinnerSize = 20,
  });

  final MeltButtonVariant variant;
  final MeltShape shape;
  final Widget child;
  final VoidCallback? onPressed;
  final bool loading;

  /// Accessibility label. When non-null the [child]'s own semantics are dropped.
  final String? semanticLabel;
  final BoxConstraints constraints;
  final EdgeInsetsGeometry padding;
  final double spinnerSize;

  @override
  State<MeltButtonChrome> createState() => _MeltButtonChromeState();
}

class _MeltButtonChromeState extends State<MeltButtonChrome> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.variant;
    final child = widget.child;
    final onPressed = widget.onPressed;
    final loading = widget.loading;
    final semanticLabel = widget.semanticLabel;
    final palette = MeltButtonColors.resolve(context.colors, variant);
    final border = palette.border;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pressed = _pressed && _enabled && !reduceMotion;
    final surfaceShape = MeltShapeBorder(
      widget.shape,
      phase: pressed ? 1 : 0,
      side: border == null ? BorderSide.none : BorderSide(color: border),
    );

    final hidden = ExcludeSemantics(
      excluding: semanticLabel != null,
      child: Opacity(opacity: loading ? 0 : 1, child: child),
    );
    final Widget content = Stack(
      alignment: Alignment.center,
      children: [
        hidden,
        if (loading)
          ExcludeSemantics(
            child: MeltButtonSpinner(
              size: widget.spinnerSize,
              color: palette.spinner,
            ),
          ),
      ],
    );

    // A 36 / 40 / 44 dp button keeps its size and look; its semantics and touch area span 48 dp.
    return TapTarget(
      container: true,
      properties: SemanticsProperties(
        button: true,
        enabled: _enabled,
        label: semanticLabel,
        onTap: _enabled ? onPressed : null,
      ),
      child: AnimatedScale(
        scale: pressed ? MeltMotion.pressedScale : 1,
        duration: MeltMotion.button,
        curve: MeltMotion.melt,
        child: Opacity(
          opacity: _enabled ? 1 : 0.5,
          child: Material(
            color: palette.background ?? Colors.transparent,
            shape: surfaceShape,
            clipBehavior: Clip.antiAlias,
            animationDuration: reduceMotion ? Duration.zero : MeltMotion.morph,
            child: InkWell(
              onTap: _enabled ? onPressed : null,
              onHighlightChanged: _setPressed,
              customBorder: surfaceShape,
              splashColor: palette.ripple,
              highlightColor: Colors.transparent,
              hoverColor: palette.ripple.withValues(alpha: 0.08),
              focusColor: palette.ripple.withValues(alpha: 0.12),
              excludeFromSemantics: true,
              child: ConstrainedBox(
                constraints: widget.constraints,
                child: Padding(
                  padding: widget.padding,
                  child: Align(widthFactor: 1, heightFactor: 1, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 2dp round-cap indeterminate arc (the Android spinner) used inside the buttons.
///
/// Honours the platform "remove animations" setting by drawing a still arc.
class MeltButtonSpinner extends StatefulWidget {
  const MeltButtonSpinner({super.key, this.size = 20, required this.color});

  final double size;
  final Color color;

  @override
  State<MeltButtonSpinner> createState() => _MeltButtonSpinnerState();
}

class _MeltButtonSpinnerState extends State<MeltButtonSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0.38;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _SpinnerPainter(_controller, widget.color),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter(this.progress, this.color) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  static const double _stroke = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    // Two turns per cycle keep the loop seamless; the arc breathes between 27 and 270 degrees.
    final start = -math.pi / 2 + 4 * math.pi * t;
    final sweep =
        math.pi * 0.15 +
        math.pi * 1.35 * (0.5 - 0.5 * math.cos(2 * math.pi * t));
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect.deflate(_stroke / 2),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) =>
      old.color != color || old.progress != progress;
}

import 'package:flutter/material.dart';

import '../foundation/pressable.dart';
import '../shapes/melt_shapes.dart';
import '../tokens/melt_motion.dart';
import '../tokens/melt_radius.dart';
import '../tokens/melt_theme.dart';
import '../tokens/melt_typography.dart';
import 'melt_text.dart';

/// Solid card surface (`MeltCard`): radius 18 (or an organic [shape]), card background, 1dp border, no elevation.
///
/// Compose it with [MeltCardHeader], [MeltCardContent] and [MeltCardFooter]:
///
/// ```dart
/// MeltCard(
///   child: Column(
///     crossAxisAlignment: CrossAxisAlignment.stretch,
///     mainAxisSize: MainAxisSize.min,
///     children: [
///       MeltCardHeader(children: [MeltCardTitle('Plan'), MeltCardDescription('Billed monthly')]),
///       MeltCardContent(child: Text('...')),
///     ],
///   ),
/// )
/// ```
///
/// With [onTap] the whole card is a pressable button (dims while pressed).
class MeltCard extends StatelessWidget {
  const MeltCard({
    super.key,
    this.child,
    this.radius,
    this.padding,
    this.color,
    this.bordered = true,
    this.onTap,
    this.shape,
  });

  final Widget? child;

  /// Defaults to [MeltRadius.lgAll] (18).
  final BorderRadius? radius;

  /// Extra padding around [child]. The header/content/footer helpers carry their own padding,
  /// so this is null by default.
  final EdgeInsetsGeometry? padding;

  /// Defaults to `colors.card`.
  final Color? color;

  /// Paints the 1dp `border` outline (default true).
  final bool bordered;

  final VoidCallback? onTap;

  /// An organic silhouette (e.g. [MeltShape.wavyRectangle] for promo cards). Wins over
  /// [radius]. Keep dense or form content on the default rounded rectangle.
  final MeltShape? shape;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget card = Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: shape == null
          ? BoxDecoration(
              color: color ?? colors.card,
              borderRadius: radius ?? MeltRadius.lgAll,
              border: bordered ? Border.all(color: colors.border) : null,
            )
          : ShapeDecoration(
              color: color ?? colors.card,
              shape: MeltShapeBorder(
                shape!,
                side: bordered
                    ? BorderSide(color: colors.border)
                    : BorderSide.none,
              ),
            ),
      child: child,
    );
    if (onTap != null) {
      card = MeltPressable(
        onTap: onTap,
        pressedScale: MeltMotion.pressedScale,
        child: card,
      );
    }
    return card;
  }
}

/// Combines the optional [child] with [children] into one list.
List<Widget> _slotChildren(Widget? child, List<Widget> children) => [
  ?child,
  ...children,
];

/// Card header: padding (20, 20, 20, 8), 6dp between its children. Fills the card width.
class MeltCardHeader extends StatelessWidget {
  const MeltCardHeader({super.key, this.child, this.children = const []});

  final Widget? child;
  final List<Widget> children;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(20, 20, 20, 8);

  @override
  Widget build(BuildContext context) {
    final items = _slotChildren(child, children);
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: items,
        ),
      ),
    );
  }
}

/// Card title (`cardTitle`, card foreground). Announced as a heading.
class MeltCardTitle extends StatelessWidget {
  const MeltCardTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MeltText(
      text,
      variant: MeltTextVariant.cardTitle,
      color: context.colors.cardForeground,
    ),
  );
}

/// Card description (`cardDescription`, muted).
class MeltCardDescription extends StatelessWidget {
  const MeltCardDescription(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => MeltText(
    text,
    variant: MeltTextVariant.cardDescription,
    color: context.colors.mutedForeground,
  );
}

/// Card body: horizontal 20, vertical 12. Fills the card width.
class MeltCardContent extends StatelessWidget {
  const MeltCardContent({super.key, this.child, this.children = const []});

  final Widget? child;
  final List<Widget> children;

  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 12,
  );

  @override
  Widget build(BuildContext context) {
    final items = _slotChildren(child, children);
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: padding,
        child: items.length == 1
            ? items.single
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items,
              ),
      ),
    );
  }
}

/// Card footer row: padding (20, 8, 20, 20), 8dp between its children.
class MeltCardFooter extends StatelessWidget {
  const MeltCardFooter({super.key, this.child, this.children = const []});

  final Widget? child;
  final List<Widget> children;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(20, 8, 20, 20);

  @override
  Widget build(BuildContext context) {
    final items = _slotChildren(child, children);
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: padding,
        child: Row(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: items,
        ),
      ),
    );
  }
}

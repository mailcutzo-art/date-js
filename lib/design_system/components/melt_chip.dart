import 'package:flutter/material.dart';

import '../foundation/pressable.dart';
import '../icons/melt_icon.dart';
import '../shapes/melt_shapes.dart';
import '../tokens/melt_motion.dart';
import '../tokens/melt_theme.dart';
import '../tokens/melt_typography.dart';

/// Small selectable organic pill (filters, tags): padding h14 v8, 12/600 label. Selected is
/// `primary` with a check mark (state is never shown by colour alone); unselected is `muted`
/// with a hairline border. An optional [icon] leads and a [count] follows the label in a lighter weight.
///
/// With an [onTap] the chip is a button (pressed dims to 80 %, `selected` is exposed); without
/// one it is a read-only label.
class MeltChip extends StatelessWidget {
  const MeltChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final MeltIcons? icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = selected ? colors.primary : colors.muted;
    final foreground = selected ? colors.primaryForeground : colors.foreground;
    final base = MeltTypography.of(MeltTextVariant.badge);
    final countValue = count;

    final leading = icon ?? (selected ? MeltIcons.check : null);
    final pill = AnimatedContainer(
      duration: MeltMotion.of(context, MeltMotion.component),
      curve: MeltMotion.melt,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: ShapeDecoration(
        color: background,
        shape: MeltShapeBorder(
          MeltShape.organicPill,
          phase: selected ? 1 : 0,
          side: selected ? BorderSide.none : BorderSide(color: colors.border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[
            MeltIcon(leading, size: MeltIconSize.sm, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: base.copyWith(color: foreground),
            ),
          ),
          if (countValue != null) ...[
            const SizedBox(width: 6),
            Text(
              '$countValue',
              maxLines: 1,
              style: base.copyWith(
                color: foreground.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );

    final semanticsLabel = countValue == null ? label : '$label, $countValue';
    if (onTap == null) {
      return Semantics(
        label: semanticsLabel,
        selected: selected,
        child: ExcludeSemantics(child: pill),
      );
    }
    return MeltPressable(
      onTap: onTap,
      pressedOpacity: 0.8,
      selected: selected,
      semanticLabel: semanticsLabel,
      child: ExcludeSemantics(child: pill),
    );
  }
}

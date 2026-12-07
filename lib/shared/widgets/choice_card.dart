import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// A full-width option row for single or multiple choice. The selected one gets a thicker
/// border and a check mark, so the choice never rests on colour alone.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
    this.description,
    this.multiple = false,
    this.icon,
    super.key,
  });

  /// Optional leading icon, in a soft circle.
  final MeltIcons? icon;

  final String label;
  final String? description;
  final bool selected;
  final VoidCallback onTap;

  /// Checkbox semantics (several can be on) instead of a radio group.
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      checked: multiple ? selected : null,
      inMutuallyExclusiveGroup: !multiple,
      child: MeltPressable(
        onTap: onTap,
        semanticLabel: description == null ? label : '$label. $description',
        selected: selected,
        child: AnimatedContainer(
          duration: MeltMotion.of(context, MeltMotion.component),
          constraints: const BoxConstraints(minHeight: MeltSize.buttonPrimary),
          padding: const EdgeInsets.symmetric(
            horizontal: MeltSpace.s18,
            vertical: MeltSpace.md,
          ),
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.10)
                : colors.surface,
            borderRadius: MeltRadius.lgAll,
            border: Border.all(
              color: selected ? colors.primaryText : colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: selected
                        ? colors.primary.withValues(alpha: 0.16)
                        : colors.surfaceElevated,
                    shape: const MeltShapeBorder(MeltShape.organicPebble),
                  ),
                  child: MeltIcon(
                    icon!,
                    size: MeltIconSize.lg,
                    color: selected ? colors.primaryText : colors.foreground,
                  ),
                ),
                const SizedBox(width: MeltSpace.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MeltText(label, variant: MeltTextVariant.large),
                    if (description != null) ...[
                      const SizedBox(height: MeltSpace.s2),
                      MeltText(
                        description!,
                        variant: MeltTextVariant.small,
                        color: colors.textSecondary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: MeltSpace.md),
              if (selected)
                MeltIcon(MeltIcons.checkCircle, color: colors.primaryText)
              else
                const SizedBox(width: MeltIconSize.lg),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// Wrapping list of interest chips. With [onToggle] the chips are selectable; without it they
/// are read-only [InterestTag]s and [highlight] (interests shared with the viewer) turns Lilac
/// with a heart, so sharing is not shown by colour alone.
class InterestChips extends StatelessWidget {
  const InterestChips({
    required this.interests,
    this.selected = const {},
    this.highlight = const {},
    this.onToggle,
    super.key,
  });

  final List<String> interests;
  final Set<String> selected;
  final Set<String> highlight;
  final ValueChanged<String>? onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: MeltSpace.sm,
      runSpacing: MeltSpace.sm,
      children: [
        for (final interest in interests)
          if (onToggle != null)
            MeltChip(
              label: interest,
              selected: selected.contains(interest),
              onTap: () => onToggle!(interest),
            )
          else
            InterestTag(
              label: interest,
              highlighted: highlight.contains(interest),
            ),
      ],
    );
  }
}

/// Read-only organic pill for an interest. [highlighted] (shared with the viewer) fills it
/// Lilac and adds a small heart.
class InterestTag extends StatelessWidget {
  const InterestTag({
    required this.label,
    this.highlighted = false,
    this.onDark = false,
    super.key,
  });

  final String label;
  final bool highlighted;

  /// On a photo scrim: a translucent fill that keeps text readable over any photo.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = highlighted
        ? colors.lilac
        : (onDark
              ? colors.ink.withValues(alpha: 0.55)
              : colors.surfaceElevated);
    final ink = highlighted
        ? colors.onLightAccent
        : (onDark ? colors.inkForeground : colors.foreground);
    return Semantics(
      label: highlighted ? '$label, you both like this' : label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MeltSpace.md,
            vertical: MeltSpace.s6,
          ),
          decoration: ShapeDecoration(
            color: fill,
            shape: const MeltShapeBorder(MeltShape.organicPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (highlighted) ...[
                MeltIcon(MeltIcons.heart, size: MeltIconSize.sm, color: ink),
                const SizedBox(width: MeltSpace.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MeltTypography.of(MeltTextVariant.badge)
                      .copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Selectable chips in named groups (interests, desires), with a cap of [max] picks: once it
/// is reached the remaining chips are disabled.
class GroupedChipPicker extends StatelessWidget {
  const GroupedChipPicker({
    required this.groups,
    required this.selected,
    required this.onToggle,
    required this.max,
    super.key,
  });

  final List<({String name, List<String> options})> groups;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final int max;

  @override
  Widget build(BuildContext context) {
    final full = selected.length >= max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in groups) ...[
          SectionLabel(group.name),
          const SizedBox(height: MeltSpace.s10),
          Wrap(
            spacing: MeltSpace.sm,
            runSpacing: MeltSpace.sm,
            children: [
              for (final option in group.options)
                MeltChip(
                  label: option,
                  selected: selected.contains(option),
                  onTap: full && !selected.contains(option)
                      ? null
                      : () => onToggle(option),
                ),
            ],
          ),
          const SizedBox(height: MeltSpace.xl),
        ],
      ],
    );
  }
}

/// Brand-art cream pill, used only by the welcome posters. [highlighted] fills it magenta.
class CreamChip extends StatelessWidget {
  const CreamChip({required this.label, this.highlighted = false, super.key});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      selected: highlighted,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: highlighted ? MeltPalette.hotMagenta : MeltPalette.cream,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MeltTypography.of(MeltTextVariant.badge)
                .copyWith(color: MeltPalette.nightInk),
          ),
        ),
      ),
    );
  }
}

/// "You both like Hiking and Coffee." for the [shared] interests.
String bothLike(Set<String> shared) {
  final list = shared.toList();
  if (list.length == 1) return 'You both like ${list.first}.';
  final head = list.take(list.length - 1).join(', ');
  return 'You both like $head and ${list.last}.';
}

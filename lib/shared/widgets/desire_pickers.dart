import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/desires.dart';
import 'choice_card.dart';
import 'interest_chips.dart';

/// The curated desire chips, grouped, up to [kMaxDesires]. No free text.
class DesireChipPicker extends StatelessWidget {
  const DesireChipPicker({
    required this.selected,
    required this.onToggle,
    this.title,
    super.key,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  /// A section label shown on the same line as the counter.
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (title != null)
              Expanded(child: SectionLabel(title!))
            else
              const Spacer(),
            MeltText(
              '${selected.length}/$kMaxDesires',
              variant: MeltTextVariant.small,
              color: context.colors.textSecondary,
              semanticsLabel: '${selected.length} of $kMaxDesires picked',
            ),
          ],
        ),
        const SizedBox(height: MeltSpace.sm),
        GroupedChipPicker(
          groups: [
            for (final g in kDesireGroups) (name: g.name, options: g.tags),
          ],
          selected: selected,
          max: kMaxDesires,
          onToggle: onToggle,
        ),
      ],
    );
  }
}

/// Who can see the desires: Only me (default), Matches only, Matches I choose.
class DesireVisibilityPicker extends StatelessWidget {
  const DesireVisibilityPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final DesireVisibility value;
  final ValueChanged<DesireVisibility> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final v in DesireVisibility.values) ...[
          ChoiceCard(
            label: v.label,
            description: v.description,
            icon: switch (v) {
              DesireVisibility.onlyMe => MeltIcons.lock,
              DesireVisibility.matches => MeltIcons.users,
              DesireVisibility.chosen => MeltIcons.chat,
            },
            selected: value == v,
            onTap: () => onChanged(v),
          ),
          const SizedBox(height: MeltSpace.s10),
        ],
      ],
    );
  }
}

/// Toggles [tag] in [current], refusing to go past [kMaxDesires].
Set<String> toggleDesire(Set<String> current, String tag) {
  final next = {...current};
  if (!next.remove(tag) && next.length < kMaxDesires) next.add(tag);
  return next;
}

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
    super.key,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: MeltText(
            '${selected.length}/$kMaxDesires',
            variant: MeltTextVariant.small,
            semanticsLabel: '${selected.length} of $kMaxDesires picked',
          ),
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

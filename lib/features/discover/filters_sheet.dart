import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/gender.dart';
import '../../domain/models/looking_for.dart';
import '../../domain/models/preferences.dart';
import '../../shared/widgets/preference_slider.dart';

/// Bottom sheet to edit who shows up in discovery: the same [Preferences] fields as setup
/// (interested in, age, distance, looking for) plus verified only. Resolves with the new
/// preferences when the user taps Apply (null when dismissed). [verifiedUnlocked] (Premium, or
/// a verified user) enables the verified-only switch; otherwise it calls [onLockedTap].
Future<Preferences?> showFiltersSheet(
  BuildContext context, {
  required Preferences current,
  required bool verifiedUnlocked,
  required VoidCallback onLockedTap,
}) {
  return showMeltBottomSheet<Preferences>(
    context,
    builder: (context) => _FiltersBody(
      initial: current,
      verifiedUnlocked: verifiedUnlocked,
      onLockedTap: onLockedTap,
    ),
  );
}

class _FiltersBody extends StatefulWidget {
  const _FiltersBody({
    required this.initial,
    required this.verifiedUnlocked,
    required this.onLockedTap,
  });

  final Preferences initial;
  final bool verifiedUnlocked;
  final VoidCallback onLockedTap;

  @override
  State<_FiltersBody> createState() => _FiltersBodyState();
}

class _FiltersBodyState extends State<_FiltersBody> {
  late Preferences _p = widget.initial;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHeader(children: [SheetTitle('Filters')]),
          const SizedBox(height: MeltSpace.md),
          const SectionLabel('Show me'),
          const SizedBox(height: MeltSpace.s10),
          Wrap(
            spacing: MeltSpace.sm,
            runSpacing: MeltSpace.sm,
            children: [
              for (final g in Gender.values)
                MeltChip(
                  label: g.plural,
                  selected: _p.interestedIn.contains(g),
                  onTap: () => setState(() {
                    final next = {..._p.interestedIn};
                    if (!next.remove(g)) next.add(g);
                    if (next.isNotEmpty) _p = _p.copyWith(interestedIn: next);
                  }),
                ),
            ],
          ),
          const SizedBox(height: MeltSpace.lg),
          PreferenceRangeSlider(
            label: 'Age',
            valueText: '${_p.minAge} to ${_p.maxAge}',
            values: RangeValues(_p.minAge.toDouble(), _p.maxAge.toDouble()),
            min: kMinAgePref.toDouble(),
            max: kMaxAgePref.toDouble(),
            divisions: kMaxAgePref - kMinAgePref,
            onChanged: (v) => setState(
              () => _p = _p.copyWith(
                minAge: v.start.round(),
                maxAge: v.end.round(),
              ),
            ),
          ),
          PreferenceSlider(
            label: 'Maximum distance',
            valueText: '${_p.maxDistanceKm} km',
            value: _p.maxDistanceKm.toDouble(),
            min: kMinDistanceKm.toDouble(),
            max: kMaxDistanceKm.toDouble(),
            divisions: kMaxDistanceKm - kMinDistanceKm,
            onChanged: (v) =>
                setState(() => _p = _p.copyWith(maxDistanceKm: v.round())),
          ),
          const SizedBox(height: MeltSpace.sm),
          const SectionLabel('Looking for'),
          const SizedBox(height: MeltSpace.xs),
          const MeltText(
            'Pick none to see everyone.',
            variant: MeltTextVariant.muted,
          ),
          const SizedBox(height: MeltSpace.s10),
          Wrap(
            spacing: MeltSpace.sm,
            runSpacing: MeltSpace.sm,
            children: [
              for (final l in LookingFor.values)
                MeltChip(
                  label: l.label,
                  selected: _p.lookingFor.contains(l),
                  onTap: () => setState(() {
                    final next = {..._p.lookingFor};
                    if (!next.remove(l)) next.add(l);
                    _p = _p.copyWith(lookingFor: next);
                  }),
                ),
            ],
          ),
          const SizedBox(height: MeltSpace.lg),
          Row(
            children: [
              const Expanded(
                child: MeltText(
                  'Verified profiles only',
                  variant: MeltTextVariant.p,
                ),
              ),
              if (!widget.verifiedUnlocked)
                const Padding(
                  padding: EdgeInsets.only(right: MeltSpace.sm),
                  child: MeltBadge(
                    text: 'Locked',
                    variant: MeltBadgeVariant.amber,
                    small: true,
                  ),
                ),
              MeltSwitch(
                value: _p.verifiedOnly,
                semanticLabel: 'Verified profiles only',
                onChanged: (v) {
                  if (!widget.verifiedUnlocked) {
                    widget.onLockedTap();
                    return;
                  }
                  setState(() => _p = _p.copyWith(verifiedOnly: v));
                },
              ),
            ],
          ),
          const SizedBox(height: MeltSpace.xl),
          Row(
            children: [
              Expanded(
                child: MeltButton(
                  label: 'Reset',
                  variant: MeltButtonVariant.outline,
                  expand: true,
                  onPressed: () => setState(() => _p = const Preferences()),
                ),
              ),
              const SizedBox(width: MeltSpace.md),
              Expanded(
                flex: 2,
                child: MeltButton(
                  label: 'Apply',
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(_p),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

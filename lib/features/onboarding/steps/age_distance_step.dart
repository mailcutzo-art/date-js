import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/preferences.dart';
import '../../../shared/widgets/preference_slider.dart';
import '../setup_step_scaffold.dart';

/// Step 6: the age range (18–80, prefilled ±5 years around the user) and the maximum distance
/// (1–150 km). Continue saves the shown values, defaults included.
class AgeDistanceStep extends ConsumerWidget {
  const AgeDistanceStep({required this.onNext, this.now, super.key});

  final VoidCallback onNext;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final range = draft.ageRange((now ?? DateTime.now)());
    return SetupStepScaffold(
      title: 'Age and distance',
      subtitle: 'Who shows up in your feed. You can change this any time.',
      onCta: () {
        notifier.update(
          (d) => d.copyWith(minAge: range.min, maxAge: range.max),
        );
        onNext();
      },
      child: Column(
        children: [
          PreferenceRangeSlider(
            label: 'Age',
            valueText: '${range.min} to ${range.max}',
            values: RangeValues(range.min.toDouble(), range.max.toDouble()),
            min: kMinAgePref.toDouble(),
            max: kMaxAgePref.toDouble(),
            divisions: kMaxAgePref - kMinAgePref,
            onChanged: (v) => notifier.update(
              (d) => d.copyWith(minAge: v.start.round(), maxAge: v.end.round()),
            ),
          ),
          const SizedBox(height: MeltSpace.lg),
          PreferenceSlider(
            label: 'Maximum distance',
            valueText: '${draft.maxDistanceKm} km',
            value: draft.maxDistanceKm.toDouble(),
            min: kMinDistanceKm.toDouble(),
            max: kMaxDistanceKm.toDouble(),
            divisions: kMaxDistanceKm - kMinDistanceKm,
            onChanged: (v) =>
                notifier.update((d) => d.copyWith(maxDistanceKm: v.round())),
          ),
        ],
      ),
    );
  }
}

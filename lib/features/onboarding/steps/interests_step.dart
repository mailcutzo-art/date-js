import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/interest.dart';
import '../../../shared/widgets/interest_chips.dart';
import '../setup_step_scaffold.dart';

/// Step 8: 3 to 10 interests from the fixed groups. They power "You both like…" on cards.
class InterestsStep extends ConsumerWidget {
  const InterestsStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(onboardingProvider.select((d) => d.interests));
    final count = selected.length;
    return SetupStepScaffold(
      title: 'What are you into?',
      subtitle:
          'Pick $kMinInterests to $kMaxInterests. We\'ll show what you have in common.',
      ctaEnabled: count >= kMinInterests,
      ctaLabel: count >= kMinInterests
          ? 'Continue'
          : 'Pick ${kMinInterests - count} more',
      onCta: onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: MeltText(
              '$count/$kMaxInterests',
              variant: MeltTextVariant.small,
              semanticsLabel: '$count of $kMaxInterests picked',
            ),
          ),
          const SizedBox(height: MeltSpace.sm),
          GroupedChipPicker(
            groups: [
              for (final g in kInterestGroups)
                (name: g.name, options: g.interests),
            ],
            selected: selected,
            max: kMaxInterests,
            onToggle: (interest) =>
                ref.read(onboardingProvider.notifier).update((d) {
                  final next = {...d.interests};
                  if (!next.remove(interest) && next.length < kMaxInterests) {
                    next.add(interest);
                  }
                  return d.copyWith(interests: next);
                }),
          ),
        ],
      ),
    );
  }
}

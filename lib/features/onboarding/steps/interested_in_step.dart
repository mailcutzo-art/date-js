import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/gender.dart';
import '../../../shared/widgets/choice_card.dart';
import '../setup_step_scaffold.dart';

/// Step 4: who the user wants to see (at least one). Becomes `Preferences.interestedIn`.
class InterestedInStep extends ConsumerWidget {
  const InterestedInStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      onboardingProvider.select((d) => d.interestedIn),
    );
    return SetupStepScaffold(
      title: 'Who would you like to meet?',
      subtitle:
          'Pick everyone you\'re open to. You can change this in filters.',
      ctaEnabled: selected.isNotEmpty,
      onCta: onNext,
      child: Column(
        children: [
          for (final g in Gender.values) ...[
            ChoiceCard(
              label: g.plural,
              multiple: true,
              selected: selected.contains(g),
              onTap: () => ref.read(onboardingProvider.notifier).update((d) {
                final next = {...d.interestedIn};
                if (!next.remove(g)) next.add(g);
                return d.copyWith(interestedIn: next);
              }),
            ),
            const SizedBox(height: MeltSpace.s10),
          ],
        ],
      ),
    );
  }
}

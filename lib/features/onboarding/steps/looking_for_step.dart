import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/looking_for.dart';
import '../../../shared/widgets/choice_card.dart';
import '../../../shared/widgets/looking_for_badge.dart';
import '../setup_step_scaffold.dart';

/// Step 5: what the user is here for. Shown on their profile as a small badge.
class LookingForStep extends ConsumerWidget {
  const LookingForStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(onboardingProvider.select((d) => d.lookingFor));
    return SetupStepScaffold(
      title: 'What are you looking for?',
      subtitle: 'It shows on your profile, so people know where you stand.',
      ctaEnabled: value != null,
      onCta: onNext,
      child: Column(
        children: [
          for (final l in LookingFor.values) ...[
            ChoiceCard(
              label: l.label,
              icon: lookingForIcon(l),
              selected: value == l,
              onTap: () => ref
                  .read(onboardingProvider.notifier)
                  .update((d) => d.copyWith(lookingFor: l)),
            ),
            const SizedBox(height: MeltSpace.s10),
          ],
        ],
      ),
    );
  }
}

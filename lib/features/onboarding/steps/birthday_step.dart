import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../core/config/app_info.dart';
import '../../../design_system/design_system.dart';
import '../setup_step_scaffold.dart';

/// Step 2: date of birth, the age gate. People under 18 are stopped with a kind message.
/// Only the age is public, and the date cannot be changed later without support.
class BirthdayStep extends ConsumerWidget {
  const BirthdayStep({required this.onNext, this.now, super.key});

  final VoidCallback onNext;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final age = draft.ageAt((now ?? DateTime.now)());
    final underage = age != null && age < kMinAge;
    final colors = context.colors;
    return SetupStepScaffold(
      title: 'When\'s your birthday?',
      subtitle: 'We show your age, never your birthday.',
      ctaEnabled: age != null && !underage,
      onCta: onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MeltBirthdayField(
            value: draft.birthday,
            now: now,
            onChanged: (value) => ref
                .read(onboardingProvider.notifier)
                .update((d) => d.copyWith(birthday: value)),
          ),
          const SizedBox(height: MeltSpace.xl),
          if (age != null && !underage)
            Semantics(
              liveRegion: true,
              child: MeltText(
                'You\'re $age',
                variant: MeltTextVariant.headlineMedium,
                color: colors.primaryText,
              ),
            ),
          if (underage)
            Semantics(
              liveRegion: true,
              child: MeltCard(
                color: colors.surfaceElevated,
                bordered: false,
                padding: const EdgeInsets.all(MeltSpace.lg),
                child: const MeltText(
                  'Sorry, you must be $kMinAge or older to use $kAppName. '
                  'We\'d love to see you here when you are.',
                  variant: MeltTextVariant.p,
                ),
              ),
            ),
          const SizedBox(height: MeltSpace.lg),
          MeltText(
            'Your age is public; your date of birth is not. You can\'t change it '
            'later without contacting support, so make sure it\'s right.',
            variant: MeltTextVariant.small,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}

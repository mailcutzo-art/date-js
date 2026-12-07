import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../shared/widgets/profile_photo_card.dart';
import '../setup_step_scaffold.dart';

/// Last step: a preview of the profile as others will see it, and the way into the feed.
class DoneStep extends ConsumerWidget {
  const DoneStep({
    required this.onFinish,
    this.saving = false,
    this.now,
    super.key,
  });

  final VoidCallback onFinish;
  final bool saving;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final profile = draft.toProfile((now ?? DateTime.now)());
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(child: Confetti(trigger: 1)),
        ),
        SetupStepScaffold(
          title: 'You\'re all set, ${profile.name}!',
          subtitle:
              'This is how people will see you. You can edit it any time.',
          ctaLabel: 'Start exploring',
          loading: saving,
          onCta: onFinish,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ProfilePhotoCard(profile: profile, interactive: false),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

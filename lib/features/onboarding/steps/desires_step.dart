import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../shared/widgets/desire_pickers.dart';
import '../setup_step_scaffold.dart';

/// Step 7 (optional): desires. A consent screen comes first ("What sparks you?"); only after
/// "Add my desires" does the curated picker and its visibility control appear. Everything is
/// hidden from everyone by default.
class DesiresStep extends ConsumerStatefulWidget {
  const DesiresStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<DesiresStep> createState() => _DesiresStepState();
}

class _DesiresStepState extends ConsumerState<DesiresStep> {
  /// Past the consent screen. Someone who already agreed (a resumed setup) starts here.
  late bool _picking = ref.read(onboardingProvider).desiresConsent == true;

  OnboardingController get _notifier => ref.read(onboardingProvider.notifier);

  void _skip() {
    _notifier.update(
      (d) => d.copyWith(desiresConsent: false, desires: const {}),
    );
    widget.onNext();
  }

  void _consent() {
    _notifier.update((d) => d.copyWith(desiresConsent: true));
    setState(() => _picking = true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MeltMotion.of(context, MeltMotion.component),
      child: _picking ? _picker(context) : _consentScreen(context),
    );
  }

  Widget _consentScreen(BuildContext context) {
    final colors = context.colors;
    const points = [
      (MeltIcons.check, 'This is optional.'),
      (MeltIcons.eyeOff, 'It is hidden from everyone by default.'),
      (MeltIcons.lock, 'You choose if and when a match can see it.'),
      (MeltIcons.trash, 'You can delete it at any time.'),
    ];
    return SetupStepScaffold(
      key: const ValueKey('consent'),
      title: 'What sparks you?',
      titleStyle: MeltTextVariant.romantic,
      subtitle: 'Add a few desires to find people who want the same things.',
      ctaLabel: 'Add my desires',
      onCta: _consent,
      secondaryLabel: 'Skip for now',
      onSecondary: _skip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icon, text) in points) ...[
            Row(
              children: [
                MeltIcon(icon, color: colors.primaryText),
                const SizedBox(width: MeltSpace.md),
                Expanded(child: MeltText(text, variant: MeltTextVariant.p)),
              ],
            ),
            const SizedBox(height: MeltSpace.lg),
          ],
        ],
      ),
    );
  }

  Widget _picker(BuildContext context) {
    final draft = ref.watch(onboardingProvider);
    return SetupStepScaffold(
      key: const ValueKey('picker'),
      title: 'Your desires',
      subtitle: 'Pick up to 10. Only these curated words exist: no free text.',
      onCta: draft.desires.isEmpty ? _skip : widget.onNext,
      ctaLabel: draft.desires.isEmpty ? 'Skip' : 'Continue',
      secondaryLabel: draft.desires.isEmpty ? null : 'Skip',
      onSecondary: _skip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DesireChipPicker(
            selected: draft.desires,
            onToggle: (tag) => _notifier.update(
              (d) => d.copyWith(desires: toggleDesire(d.desires, tag)),
            ),
          ),
          const SectionLabel('Who can see them'),
          const SizedBox(height: MeltSpace.s10),
          DesireVisibilityPicker(
            value: draft.desireVisibility,
            onChanged: (v) =>
                _notifier.update((d) => d.copyWith(desireVisibility: v)),
          ),
          MeltText(
            'Change this or delete them any time in Me, Privacy, Desires.',
            variant: MeltTextVariant.small,
            color: context.colors.textSecondary,
          ),
        ],
      ),
    );
  }
}

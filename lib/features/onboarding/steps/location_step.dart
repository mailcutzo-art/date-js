import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../core/config/app_info.dart';
import '../../../design_system/design_system.dart';
import '../setup_step_scaffold.dart';

/// Step 11: where you are. Only the city and a distance are ever shown, never coordinates. "Use my location" runs the permission explainer; the demo build then
/// fills in a sample city (a real build reads the GPS fix and reverse-geocodes it).
class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  late final TextEditingController _city = TextEditingController(
    text: ref.read(onboardingProvider).city,
  );

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  Future<void> _useLocation() async {
    final allowed = await showMeltBottomSheet<bool>(
      context,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetHeader(
            children: [
              SheetTitle('Allow location access?'),
              SheetDescription(
                '$kAppName uses your location to show people near you. '
                'It is never shown as an exact spot.',
              ),
            ],
          ),
          const SizedBox(height: MeltSpace.lg),
          MeltButton(
            label: 'Allow while using the app',
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Not now',
            variant: MeltButtonVariant.ghost,
            expand: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (allowed != true || !mounted) return;
    _city.text = 'Bengaluru';
    ref
        .read(onboardingProvider.notifier)
        .update((d) => d.copyWith(city: 'Bengaluru'));
  }

  @override
  Widget build(BuildContext context) {
    final city = ref.watch(onboardingProvider).city;
    return SetupStepScaffold(
      title: 'Where are you?',
      subtitle:
          'We use it to find people nearby. Others only see your city and how far '
          'away you are.',
      ctaEnabled: city.trim().isNotEmpty,
      onCta: widget.onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MeltButton(
            label: 'Use my location',
            leadingIcon: MeltIcons.pin,
            variant: MeltButtonVariant.secondary,
            expand: true,
            size: MeltButtonSize.lg,
            onPressed: _useLocation,
          ),
          const SizedBox(height: MeltSpace.xl2),
          const SectionLabel('Or type your city'),
          const SizedBox(height: MeltSpace.sm),
          MeltTextField(
            controller: _city,
            hint: 'City',
            textCapitalization: TextCapitalization.words,
            onChanged: (v) => ref
                .read(onboardingProvider.notifier)
                .update((d) => d.copyWith(city: v)),
          ),
        ],
      ),
    );
  }
}

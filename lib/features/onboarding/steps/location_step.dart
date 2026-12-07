import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../app/providers/repository_providers.dart';
import '../../../app/providers/session_providers.dart';
import '../../../app/shell/root_shell.dart';
import '../../../core/config/app_info.dart';
import '../../../data/device/location_service.dart';
import '../../../design_system/design_system.dart';
import '../setup_step_scaffold.dart';

/// Step 11: where you are. The location comes from the phone's GPS only; it cannot be typed
/// in, and it can change once a day at most (Privacy and safety). Only the city and a
/// distance are ever shown, never coordinates. Fake-GPS readings are refused.
class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  bool _locating = false;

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
                'Others only see your city, never an exact spot. You can update '
                'it once a day.',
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
    setState(() => _locating = true);
    try {
      final status = await ref.read(sessionProvider.notifier).shareLocation();
      ref
          .read(onboardingProvider.notifier)
          .update((d) => d.copyWith(city: status.city));
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      ref
          .read(toastControllerProvider)
          .show(
            'Location is off',
            description: e.message,
            variant: ToastVariant.destructive,
            action: e.problem == LocationProblem.deniedForever
                ? ToastAction(
                    label: 'Settings',
                    onPressed: () =>
                        ref.read(locationServiceProvider).openSettings(),
                  )
                : null,
          );
    } on Object catch (error) {
      if (mounted) showOfflineToast(ref, error);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final city = ref.watch(onboardingProvider).city;
    final shared = city.trim().isNotEmpty;
    final colors = context.colors;
    return SetupStepScaffold(
      title: 'Where are you?',
      subtitle:
          'We use your phone\'s location to find people nearby. Others only see your '
          'city and how far away you are.',
      ctaEnabled: shared,
      onCta: widget.onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shared)
            Semantics(
              label: 'Location shared: $city',
              child: ExcludeSemantics(
                child: PastelCard(
                  tone: MeltTone.ice,
                  padding: const EdgeInsets.all(MeltSpace.lg),
                  child: Row(
                    children: [
                      const MeltIcon(MeltIcons.pin),
                      const SizedBox(width: MeltSpace.s10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MeltText(city, variant: MeltTextVariant.large),
                            const MeltText(
                              'From your phone\'s location',
                              variant: MeltTextVariant.small,
                            ),
                          ],
                        ),
                      ),
                      const MeltIcon(MeltIcons.checkCircle),
                    ],
                  ),
                ),
              ),
            )
          else
            MeltButton(
              label: _locating ? 'Finding you…' : 'Use my location',
              leadingIcon: MeltIcons.pin,
              variant: MeltButtonVariant.secondary,
              expand: true,
              size: MeltButtonSize.lg,
              loading: _locating,
              onPressed: _locating ? null : _useLocation,
            ),
          const SizedBox(height: MeltSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: MeltSpace.sm),
                child: MeltIcon(
                  MeltIcons.lock,
                  size: MeltIconSize.md,
                  color: colors.textSecondary,
                ),
              ),
              const Expanded(
                child: MeltText(
                  'Locations can\'t be typed in or faked, and change at most once a '
                  'day. It keeps everyone you meet real.',
                  variant: MeltTextVariant.small,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

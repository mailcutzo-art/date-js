import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../shared/widgets/photos_grid.dart';
import '../setup_step_scaffold.dart';
import 'photo_source_sheet.dart';

/// Step 9: 2 to 6 photos. The first is the cover; long-press and drag to reorder.
class PhotosStep extends ConsumerWidget {
  const PhotosStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seeds = ref.watch(onboardingProvider.select((d) => d.photoSeeds));
    final notifier = ref.read(onboardingProvider.notifier);
    final missing = kMinPhotos - seeds.length;
    return SetupStepScaffold(
      title: 'Add your photos',
      subtitle:
          'Add $kMinPhotos to $kMaxPhotos. The first one is your cover; hold and drag '
          'to reorder.',
      ctaEnabled: missing <= 0,
      onCta: onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotosGrid(
            seeds: seeds,
            maxPhotos: kMaxPhotos,
            onAdd: () async {
              if (seeds.length >= kMaxPhotos) return;
              final seed = await showPhotoSourceSheet(context, seeds.length);
              if (seed == null) return;
              notifier.update(
                (d) => d.copyWith(photoSeeds: [...d.photoSeeds, seed]),
              );
            },
            onRemove: (i) => notifier.update(
              (d) => d.copyWith(photoSeeds: [...d.photoSeeds]..removeAt(i)),
            ),
            onReorder: (from, to) => notifier.update(
              (d) =>
                  d.copyWith(photoSeeds: reorderSeeds(d.photoSeeds, from, to)),
            ),
          ),
          const SizedBox(height: MeltSpace.s14),
          MeltText(
            '${seeds.length} of $kMaxPhotos added'
            '${missing > 0 ? '  ·  $missing more needed' : ''}',
            variant: MeltTextVariant.muted,
          ),
        ],
      ),
    );
  }
}

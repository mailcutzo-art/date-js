import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../setup_step_scaffold.dart';

const int kMinHeightCm = 120;
const int kMaxHeightCm = 230;

/// Step 10: a bio (up to 300 characters, with a live counter), plus optional job and height.
class AboutStep extends ConsumerStatefulWidget {
  const AboutStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<AboutStep> createState() => _AboutStepState();
}

class _AboutStepState extends ConsumerState<AboutStep> {
  late final OnboardingDraft _initial = ref.read(onboardingProvider);
  late final _bio = TextEditingController(text: _initial.bio);
  late final _job = TextEditingController(text: _initial.job);
  late final _height = TextEditingController(
    text: _initial.heightCm?.toString() ?? '',
  );

  @override
  void dispose() {
    _bio.dispose();
    _job.dispose();
    _height.dispose();
    super.dispose();
  }

  OnboardingController get _notifier => ref.read(onboardingProvider.notifier);

  /// Null for an empty field, the value for a valid one; throws nothing.
  static int? _parseHeight(String text) {
    final v = int.tryParse(text.trim());
    if (v == null || v < kMinHeightCm || v > kMaxHeightCm) return null;
    return v;
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingProvider);
    final colors = context.colors;
    final length = draft.bio.characters.length;
    final heightText = _height.text.trim();
    final heightInvalid =
        heightText.isNotEmpty && _parseHeight(heightText) == null;
    return SetupStepScaffold(
      title: 'Tell people about you',
      subtitle: 'A few lines in your own words. Job and height are optional.',
      ctaEnabled: draft.bio.trim().isNotEmpty && !heightInvalid,
      onCta: widget.onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Bio'),
          const SizedBox(height: MeltSpace.sm),
          MeltTextField(
            controller: _bio,
            hint: 'Something that makes people want to say hi',
            semanticLabel: 'Bio',
            maxLength: kMaxBioLength,
            maxLines: 5,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => _notifier.update((d) => d.copyWith(bio: v)),
          ),
          const SizedBox(height: MeltSpace.s6),
          Align(
            alignment: Alignment.centerRight,
            child: MeltText(
              '$length/$kMaxBioLength',
              variant: MeltTextVariant.small,
              color: length >= kMaxBioLength
                  ? colors.warningText
                  : colors.textSecondary,
              semanticsLabel: '$length of $kMaxBioLength characters',
            ),
          ),
          const SizedBox(height: MeltSpace.lg),
          const SectionLabel('Job (optional)'),
          const SizedBox(height: MeltSpace.sm),
          MeltTextField(
            controller: _job,
            hint: 'What you do',
            semanticLabel: 'Job',
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => _notifier.update((d) => d.copyWith(job: v)),
          ),
          const SizedBox(height: MeltSpace.xl),
          const SectionLabel('Height (optional)'),
          const SizedBox(height: MeltSpace.sm),
          MeltTextField(
            controller: _height,
            hint: 'Height in cm',
            semanticLabel: 'Height in centimetres',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            errorText: heightInvalid
                ? 'Enter a height between $kMinHeightCm and $kMaxHeightCm cm.'
                : null,
            onChanged: (v) {
              final cm = _parseHeight(v);
              _notifier.update(
                (d) => cm == null
                    ? d.copyWith(clearHeight: true)
                    : d.copyWith(heightCm: cm),
              );
              setState(() {});
            },
          ),
        ],
      ),
    );
  }
}

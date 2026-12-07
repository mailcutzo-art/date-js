import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../setup_step_scaffold.dart';

/// Step 1: first name. 1–30 characters: letters, spaces and hyphens. Shown publicly.
class NameStep extends ConsumerStatefulWidget {
  const NameStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<NameStep> createState() => _NameStepState();
}

class _NameStepState extends ConsumerState<NameStep> {
  late final TextEditingController _name = TextEditingController(
    text: ref.read(onboardingProvider).name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(onboardingProvider.select((d) => d.name));
    final error = nameError(name);
    return SetupStepScaffold(
      title: 'What\'s your first name?',
      subtitle: 'This is how you\'ll appear on Melt.',
      ctaEnabled: isValidName(name),
      onCta: widget.onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MeltTextField(
            controller: _name,
            hint: 'Your first name',
            semanticLabel: 'First name',
            maxLength: kMaxNameLength,
            autofocus: name.isEmpty,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (isValidName(_name.text)) widget.onNext();
            },
            onChanged: (v) => ref
                .read(onboardingProvider.notifier)
                .update((d) => d.copyWith(name: v)),
          ),
          const SizedBox(height: MeltSpace.s10),
          if (error != null)
            MeltText(
              error,
              variant: MeltTextVariant.small,
              color: context.colors.errorText,
            )
          else
            MeltText(
              'Shown on your profile. Letters, spaces and hyphens.',
              variant: MeltTextVariant.small,
              color: context.colors.textSecondary,
            ),
        ],
      ),
    );
  }
}

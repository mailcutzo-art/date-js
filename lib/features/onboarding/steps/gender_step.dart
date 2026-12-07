import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/onboarding_providers.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/gender.dart';
import '../../../shared/widgets/choice_card.dart';
import '../setup_step_scaffold.dart';

/// Step 3: gender (Woman, Man, Non-binary, or a more specific identity from a searchable
/// list), optional pronouns, and whether the profile shows them.
class GenderStep extends ConsumerStatefulWidget {
  const GenderStep({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  ConsumerState<GenderStep> createState() => _GenderStepState();
}

class _GenderStepState extends ConsumerState<GenderStep> {
  late final TextEditingController _pronouns = TextEditingController(
    text: ref.read(onboardingProvider).pronouns,
  );

  @override
  void dispose() {
    _pronouns.dispose();
    super.dispose();
  }

  OnboardingController get _notifier => ref.read(onboardingProvider.notifier);

  void _setPronouns(String value) {
    _pronouns.text = value;
    _notifier.update((d) => d.copyWith(pronouns: value));
  }

  Future<void> _moreOptions() async {
    final picked = await showMeltBottomSheet<GenderOption>(
      context,
      builder: (sheet) => const _MoreGenderSheet(),
    );
    if (picked == null) return;
    _notifier.update(
      (d) => d.copyWith(gender: picked.base, genderDetail: picked.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingProvider);
    final detail = draft.genderDetail;
    final colors = context.colors;
    return SetupStepScaffold(
      title: 'How do you identify?',
      subtitle: 'Pick what fits best. You can add pronouns too.',
      ctaEnabled: draft.gender != null,
      onCta: widget.onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final g in Gender.values) ...[
            ChoiceCard(
              label: g.label,
              selected: detail == null && draft.gender == g,
              onTap: () => _notifier.update(
                (d) => d.copyWith(gender: g, clearGenderDetail: true),
              ),
            ),
            const SizedBox(height: MeltSpace.s10),
          ],
          if (detail != null) ...[
            ChoiceCard(
              label: detail,
              description: 'Tap to change',
              selected: true,
              onTap: _moreOptions,
            ),
            const SizedBox(height: MeltSpace.s10),
          ],
          MeltButton(
            label: 'More options',
            variant: MeltButtonVariant.ghost,
            trailingIcon: MeltIcons.arrowRight,
            onPressed: _moreOptions,
          ),
          const SizedBox(height: MeltSpace.xl),
          const SectionLabel('Pronouns (optional)'),
          const SizedBox(height: MeltSpace.sm),
          MeltTextField(
            controller: _pronouns,
            hint: 'e.g. she/her',
            semanticLabel: 'Pronouns',
            maxLength: kMaxPronounsLength,
            autocorrect: false,
            onChanged: (v) => _notifier.update((d) => d.copyWith(pronouns: v)),
          ),
          const SizedBox(height: MeltSpace.s10),
          Wrap(
            spacing: MeltSpace.sm,
            runSpacing: MeltSpace.sm,
            children: [
              for (final p in kPronounSuggestions)
                MeltChip(
                  label: p,
                  selected: draft.pronouns.trim() == p,
                  onTap: () => _setPronouns(p),
                ),
            ],
          ),
          const SizedBox(height: MeltSpace.xl2),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MeltText(
                      'Show my gender on my profile',
                      variant: MeltTextVariant.p,
                    ),
                    const SizedBox(height: MeltSpace.s2),
                    MeltText(
                      'Off hides it (and your pronouns). We still use it to show you '
                      'to the right people.',
                      variant: MeltTextVariant.small,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MeltSpace.md),
              MeltSwitch(
                value: draft.showGender,
                semanticLabel: 'Show my gender on my profile',
                onChanged: (v) =>
                    _notifier.update((d) => d.copyWith(showGender: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Searchable list of more specific identities.
class _MoreGenderSheet extends StatefulWidget {
  const _MoreGenderSheet();

  @override
  State<_MoreGenderSheet> createState() => _MoreGenderSheetState();
}

class _MoreGenderSheetState extends State<_MoreGenderSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final options = [
      for (final o in kMoreGenderOptions)
        if (q.isEmpty || o.label.toLowerCase().contains(q)) o,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHeader(
          children: [
            SheetTitle('More options'),
            SheetDescription('Search, then pick the identity that fits you.'),
          ],
        ),
        const SizedBox(height: MeltSpace.md),
        MeltTextField(
          hint: 'Search',
          semanticLabel: 'Search gender identities',
          leading: const MeltIcon(MeltIcons.search, size: MeltIconSize.base),
          autocorrect: false,
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: MeltSpace.md),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.45,
          ),
          child: options.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(MeltSpace.lg),
                  child: MeltText(
                    'No match. Try another word.',
                    variant: MeltTextVariant.muted,
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: MeltSpace.sm),
                  itemBuilder: (context, i) => ChoiceCard(
                    label: options[i].label,
                    selected: false,
                    onTap: () => Navigator.of(context).pop(options[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

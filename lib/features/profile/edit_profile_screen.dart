import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/onboarding_providers.dart'
    show kMinPhotos, kMaxPhotos, kMaxBioLength;
import '../../app/providers/session_providers.dart';
import '../../app/shell/root_shell.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/interest.dart';
import '../../domain/models/looking_for.dart';
import '../../domain/models/profile.dart';
import '../../shared/widgets/interest_chips.dart';
import '../../shared/widgets/photos_grid.dart';
import '../onboarding/steps/about_step.dart' show kMinHeightCm, kMaxHeightCm;
import '../onboarding/steps/photo_source_sheet.dart';
import '../../shared/brand/melt_drips.dart';

/// Edit photos (drag to reorder), bio, job, height, pronouns, "Looking for" and interests.
/// Save is disabled until the rules of setup hold again (2+ photos, 3–10 interests, a valid
/// height) and something changed.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final Profile _me = ref.read(sessionProvider).me!;
  late List<int> _seeds = [for (final p in _me.photos) p.seed];
  late Set<String> _interests = {..._me.interests};
  late final _bio = TextEditingController(text: _me.bio);
  late final _job = TextEditingController(text: _me.job ?? '');
  late final _height = TextEditingController(
    text: _me.heightCm?.toString() ?? '',
  );
  late final _pronouns = TextEditingController(text: _me.pronouns ?? '');
  late LookingFor? _lookingFor = _me.lookingFor;
  late bool _showGender = _me.showGender;

  @override
  void initState() {
    super.initState();
    for (final c in [_bio, _job, _height, _pronouns]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _bio.dispose();
    _job.dispose();
    _height.dispose();
    _pronouns.dispose();
    super.dispose();
  }

  int? get _heightCm => int.tryParse(_height.text.trim());

  bool get _heightValid {
    if (_height.text.trim().isEmpty) return true;
    final h = _heightCm;
    return h != null && h >= kMinHeightCm && h <= kMaxHeightCm;
  }

  bool get _valid =>
      _seeds.length >= kMinPhotos &&
      _interests.length >= kMinInterests &&
      _heightValid;

  bool get _changed =>
      _bio.text.trim() != _me.bio ||
      _job.text.trim() != (_me.job ?? '') ||
      _pronouns.text.trim() != (_me.pronouns ?? '') ||
      (_height.text.trim().isEmpty ? null : _heightCm) != _me.heightCm ||
      _lookingFor != _me.lookingFor ||
      _showGender != _me.showGender ||
      _seeds.length != _me.photos.length ||
      !_sameSeeds() ||
      _interests.length != _me.interests.length ||
      !_interests.containsAll(_me.interests);

  bool _sameSeeds() {
    for (var i = 0; i < _seeds.length && i < _me.photos.length; i++) {
      if (_seeds[i] != _me.photos[i].seed) return false;
    }
    return true;
  }

  Future<void> _save() async {
    final job = _job.text.trim();
    final pronouns = _pronouns.text.trim();
    try {
      await ref
          .read(sessionProvider.notifier)
          .updateMe(
            Profile(
              id: _me.id,
              name: _me.name,
              age: _me.age,
              gender: _me.gender,
              photos: [
                for (var i = 0; i < _seeds.length; i++)
                  ProfilePhoto(id: 'me-$i', seed: _seeds[i]),
              ],
              bio: _bio.text.trim(),
              city: _me.city,
              interests: _interests.toList(),
              verified: _me.verified,
              job: job.isEmpty ? null : job,
              pronouns: pronouns.isEmpty ? null : pronouns,
              showGender: _showGender,
              genderDetail: _me.genderDetail,
              lookingFor: _lookingFor,
              heightCm: _height.text.trim().isEmpty ? null : _heightCm,
            ),
          );
    } on Object catch (error) {
      if (mounted) showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    ref
        .read(toastControllerProvider)
        .show('Profile saved', variant: ToastVariant.success);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 6,
              child: SubpageHeader(
                title: 'Edit profile',
                onBack: context.pop,
                trailing: MeltButton(
                  label: 'Save',
                  size: MeltButtonSize.sm,
                  onPressed: _valid && _changed ? _save : null,
                ),
                divider: false,
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  MeltSpace.xl,
                  MeltSpace.lg,
                  MeltSpace.xl,
                  MeltSpace.xl3,
                ),
                children: [
                  const SectionLabel('Photos'),
                  const SizedBox(height: 10),
                  PhotosGrid(
                    seeds: _seeds,
                    maxPhotos: kMaxPhotos,
                    onReorder: (from, to) =>
                        setState(() => _seeds = reorderSeeds(_seeds, from, to)),
                    onAdd: () async {
                      final seed = await showPhotoSourceSheet(
                        context,
                        _seeds.length,
                      );
                      if (seed != null) {
                        setState(() => _seeds = [..._seeds, seed]);
                      }
                    },
                    onRemove: (i) =>
                        setState(() => _seeds = [..._seeds]..removeAt(i)),
                  ),
                  if (_seeds.length < kMinPhotos)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: MeltText(
                        'Keep at least $kMinPhotos photos.',
                        variant: MeltTextVariant.small,
                        color: context.colors.errorText,
                      ),
                    ),
                  const SizedBox(height: 24),
                  const SectionLabel('About me'),
                  const SizedBox(height: 8),
                  MeltTextField(
                    controller: _bio,
                    hint: 'Write something about you',
                    maxLength: kMaxBioLength,
                    maxLines: 5,
                    minLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 20),
                  const SectionLabel('Job title'),
                  const SizedBox(height: 8),
                  MeltTextField(
                    controller: _job,
                    hint: 'What do you do?',
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: MeltSpace.xl),
                  const SectionLabel('Height in cm'),
                  const SizedBox(height: MeltSpace.sm),
                  MeltTextField(
                    controller: _height,
                    hint: 'Optional',
                    semanticLabel: 'Height in centimetres',
                    keyboardType: TextInputType.number,
                    errorText: _heightValid
                        ? null
                        : 'Between $kMinHeightCm and $kMaxHeightCm cm.',
                  ),
                  const SizedBox(height: MeltSpace.xl),
                  const SectionLabel('Pronouns'),
                  const SizedBox(height: MeltSpace.sm),
                  MeltTextField(
                    controller: _pronouns,
                    hint: 'Optional, e.g. she/her',
                    semanticLabel: 'Pronouns',
                    maxLength: 20,
                    autocorrect: false,
                  ),
                  const SizedBox(height: MeltSpace.md),
                  Row(
                    children: [
                      const Expanded(
                        child: MeltText(
                          'Show my gender on my profile',
                          variant: MeltTextVariant.p,
                        ),
                      ),
                      MeltSwitch(
                        value: _showGender,
                        semanticLabel: 'Show my gender on my profile',
                        onChanged: (v) => setState(() => _showGender = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: MeltSpace.xl2),
                  const SectionLabel('Looking for'),
                  const SizedBox(height: MeltSpace.s10),
                  Wrap(
                    spacing: MeltSpace.sm,
                    runSpacing: MeltSpace.sm,
                    children: [
                      for (final l in LookingFor.values)
                        MeltChip(
                          label: l.label,
                          selected: _lookingFor == l,
                          onTap: () => setState(() => _lookingFor = l),
                        ),
                    ],
                  ),
                  const SizedBox(height: MeltSpace.xl2),
                  Row(
                    children: [
                      const Expanded(child: SectionLabel('Interests')),
                      MeltText(
                        '${_interests.length}/$kMaxInterests',
                        variant: MeltTextVariant.small,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GroupedChipPicker(
                    groups: [
                      for (final g in kInterestGroups)
                        (name: g.name, options: g.interests),
                    ],
                    selected: _interests,
                    max: kMaxInterests,
                    onToggle: (i) => setState(() {
                      final next = {..._interests};
                      if (!next.remove(i) && next.length < kMaxInterests) {
                        next.add(i);
                      }
                      _interests = next;
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

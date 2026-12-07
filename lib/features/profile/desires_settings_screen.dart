import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/desires_providers.dart';
import '../../app/shell/root_shell.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/desires.dart';
import '../../shared/widgets/desire_pickers.dart';
import '../../shared/brand/melt_drips.dart';

/// Me → Privacy → Desires: edit the chips, change who can see them, or delete them all.
/// Edits stay local until Save; a failed save keeps them and shows the offline toast.
class DesiresSettingsScreen extends ConsumerStatefulWidget {
  const DesiresSettingsScreen({super.key});

  @override
  ConsumerState<DesiresSettingsScreen> createState() =>
      _DesiresSettingsScreenState();
}

class _DesiresSettingsScreenState extends ConsumerState<DesiresSettingsScreen> {
  /// The user's edits; null until they change something.
  Desires? _edit;
  bool _saving = false;
  bool _deleting = false;

  Future<void> _save(Desires next) async {
    setState(() => _saving = true);
    try {
      await ref.read(myDesiresProvider.notifier).save(next);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _edit = null;
    });
    ref
        .read(toastControllerProvider)
        .show('Desires saved', variant: ToastVariant.success);
  }

  Future<void> _deleteAll() async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Delete all desires?',
      description:
          'This removes every desire and stops sharing them with anyone. '
          'It can\'t be undone.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete all',
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(myDesiresProvider.notifier).deleteAll();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _edit = null;
    });
    ref.read(toastControllerProvider).show('All desires deleted');
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(myDesiresProvider);
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 8,
              child: SubpageHeader(
                title: 'Desires',
                onBack: context.pop,
                divider: false,
              ),
            ),
            Expanded(
              child: switch (saved) {
                AsyncData(:final value) => _editor(value),
                AsyncError() => InlineState(
                  icon: MeltIcons.alert,
                  title: 'Could not load your desires',
                  body: 'Check your connection and try again.',
                  actionLabel: 'Try again',
                  onAction: () => ref.invalidate(myDesiresProvider),
                ),
                _ => Center(
                  child: Semantics(
                    label: 'Loading',
                    child: const CircularProgressIndicator(),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _editor(Desires saved) {
    final d = _edit ?? saved;
    final changed = _edit != null && _edit != saved;
    final colors = context.colors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              MeltSpace.xl,
              MeltSpace.lg,
              MeltSpace.xl,
              MeltSpace.xl3,
            ),
            children: [
              MeltCard(
                color: colors.surfaceElevated,
                bordered: false,
                padding: const EdgeInsets.all(MeltSpace.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MeltIcon(
                      MeltIcons.lock,
                      size: MeltIconSize.base,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: MeltSpace.md),
                    Expanded(
                      child: MeltText(
                        'Private by default. Only the people you choose ever see '
                        'these, and never on your profile card.',
                        variant: MeltTextVariant.small,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MeltSpace.xl2),
              const SectionLabel('Who can see them'),
              const SizedBox(height: MeltSpace.s10),
              DesireVisibilityPicker(
                value: d.visibility,
                onChanged: (v) =>
                    setState(() => _edit = d.copyWith(visibility: v)),
              ),
              const SizedBox(height: MeltSpace.xl),
              DesireChipPicker(
                title: 'Your desires',
                selected: d.tags,
                onToggle: (t) => setState(
                  () => _edit = d.copyWith(tags: toggleDesire(d.tags, t)),
                ),
              ),
              const SizedBox(height: MeltSpace.xl3),
              MeltButton(
                label: 'Delete all',
                variant: MeltButtonVariant.destructive,
                leadingIcon: MeltIcons.trash,
                expand: true,
                loading: _deleting,
                onPressed: saved.isEmpty && _edit == null ? null : _deleteAll,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MeltSpace.xl,
            MeltSpace.sm,
            MeltSpace.xl,
            MeltSpace.lg,
          ),
          child: MeltButton(
            label: 'Save',
            expand: true,
            size: MeltButtonSize.lg,
            loading: _saving,
            onPressed: changed ? () => _save(_edit!) : null,
          ),
        ),
      ],
    );
  }
}

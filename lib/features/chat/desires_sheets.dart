import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/desires_providers.dart';
import '../../app/router/app_routes.dart';
import '../../app/shell/root_shell.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/desires.dart';
import '../../shared/widgets/choice_card.dart';

/// "Share desires" from a chat: the user picks which of their groups the match may see. Users
/// whose desires are "Only me" are told this switches them to "Matches I choose". Users with
/// no desires yet are sent to Me → Privacy → Desires to add some.
Future<void> showShareDesiresSheet(
  BuildContext context,
  WidgetRef ref,
  Conversation conversation,
) async {
  final Desires mine;
  try {
    mine = await ref.read(myDesiresProvider.future);
  } on Object catch (error) {
    if (context.mounted) showOfflineToast(ref, error);
    return;
  }
  if (!context.mounted) return;
  if (mine.isEmpty) {
    final add = await showConfirmSheet(
      context,
      title: 'No desires yet',
      description: 'Add a few in Me → Privacy → Desires first. They stay hidden until you share them.',
      cancelLabel: 'Not now',
      confirmLabel: 'Add desires',
    );
    if (add && context.mounted) await context.push(AppRoutes.desires);
    return;
  }
  final shared = ref.read(sharedDesiresProvider(conversation.id)).value;
  await showMeltBottomSheet<void>(
    context,
    builder: (sheet) => _ShareSheet(
      conversation: conversation,
      mine: mine,
      alreadyShared: shared?.mySharedGroups ?? const {},
    ),
  );
}

class _ShareSheet extends ConsumerStatefulWidget {
  const _ShareSheet({
    required this.conversation,
    required this.mine,
    required this.alreadyShared,
  });

  final Conversation conversation;
  final Desires mine;
  final Set<String> alreadyShared;

  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  late final Set<String> _groups = widget.alreadyShared.isEmpty
      ? {...widget.mine.groupIds}
      : {...widget.alreadyShared};
  bool _saving = false;

  Future<void> _share() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(myDesiresProvider.notifier)
          .shareWith(widget.conversation.id, _groups);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ref
        .read(toastControllerProvider)
        .show(
          _groups.isEmpty
              ? 'Stopped sharing'
              : 'Shared with ${widget.conversation.other.name}',
          variant: ToastVariant.success,
        );
  }

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    final name = widget.conversation.other.name;
    final groups = [
      for (final g in kDesireGroups)
        if (mine.groupIds.contains(g.id)) g,
    ];
    final colors = context.colors;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            children: [
              SheetTitle('Share desires with $name'),
              const SheetDescription(
                'Pick what they can see. You can stop sharing any time.',
              ),
            ],
          ),
          if (mine.visibility == DesireVisibility.onlyMe) ...[
            const SizedBox(height: MeltSpace.md),
            MeltCard(
              color: colors.surfaceElevated,
              bordered: false,
              padding: const EdgeInsets.all(MeltSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MeltIcon(
                    MeltIcons.lock,
                    size: MeltIconSize.md,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: MeltSpace.sm),
                  Expanded(
                    child: MeltText(
                      'Your desires are set to "Only me". Sharing switches them to '
                      '"Matches I choose": still hidden from everyone you don\'t '
                      'share with.',
                      variant: MeltTextVariant.small,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: MeltSpace.md),
          for (final g in groups) ...[
            ChoiceCard(
              label: g.name,
              description: mine.tagsIn({g.id}).join(', '),
              multiple: true,
              selected: _groups.contains(g.id),
              onTap: () => setState(() {
                if (!_groups.remove(g.id)) _groups.add(g.id);
              }),
            ),
            const SizedBox(height: MeltSpace.sm),
          ],
          const SizedBox(height: MeltSpace.md),
          MeltButton(
            label: _groups.isEmpty && widget.alreadyShared.isNotEmpty
                ? 'Stop sharing'
                : 'Share',
            variant: MeltButtonVariant.wine,
            expand: true,
            loading: _saving,
            onPressed: _groups.isEmpty && widget.alreadyShared.isEmpty
                ? null
                : _share,
          ),
        ],
      ),
    );
  }
}

/// What [name] shared: their desire tags, grouped, with the ones the user also shared marked.
Future<void> showSharedDesiresViewer(
  BuildContext context, {
  required String name,
  required List<String> tags,
  Set<String> inCommon = const {},
}) {
  return showMeltBottomSheet<void>(
    context,
    builder: (sheet) {
      final colors = sheet.colors;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(
              children: [
                SheetTitle('$name\'s desires'),
                const SheetDescription(
                  'Shared only with you. Be kind with what you\'re trusted with.',
                ),
              ],
            ),
            const SizedBox(height: MeltSpace.md),
            for (final g in kDesireGroups)
              if (tags.any(g.tags.contains)) ...[
                SectionLabel(g.name),
                const SizedBox(height: MeltSpace.sm),
                Wrap(
                  spacing: MeltSpace.sm,
                  runSpacing: MeltSpace.sm,
                  children: [
                    for (final t in tags.where(g.tags.contains))
                      _DesireTag(
                        label: t,
                        common: inCommon.contains(t),
                        colors: colors,
                      ),
                  ],
                ),
                const SizedBox(height: MeltSpace.lg),
              ],
          ],
        ),
      );
    },
  );
}

class _DesireTag extends StatelessWidget {
  const _DesireTag({
    required this.label,
    required this.common,
    required this.colors,
  });

  final String label;
  final bool common;
  final MeltColors colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: common ? '$label, you both shared this' : label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MeltSpace.md,
            vertical: MeltSpace.sm,
          ),
          decoration: ShapeDecoration(
            color: common ? colors.lilac : colors.surfaceElevated,
            shape: const MeltShapeBorder(MeltShape.organicPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (common) ...[
                MeltIcon(
                  MeltIcons.heart,
                  size: MeltIconSize.sm,
                  color: colors.onLightAccent,
                ),
                const SizedBox(width: MeltSpace.xs),
              ],
              MeltText(
                label,
                variant: MeltTextVariant.bodySmall,
                color: common ? colors.onLightAccent : colors.foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/chat_providers.dart';
import '../../app/providers/clock_provider.dart';
import '../../app/providers/desires_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../app/router/app_routes.dart';
import '../../app/shell/root_shell.dart';
import '../../core/utils/chat_time.dart';
import '../../core/utils/typing_throttle.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/message.dart';
import '../../shared/widgets/interest_chips.dart';
import '../../shared/widgets/match_overlay.dart';
import '../../shared/widgets/message_bubble.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/typing_indicator.dart';
import '../../shared/widgets/verified_badge.dart';
import 'composer.dart';
import 'desires_sheets.dart';
import 'safety_actions.dart';
import 'view_once_viewer.dart';
import '../../shared/brand/melt_drips.dart';

/// One conversation: header with the ⋯ menu (View profile, Share desires, Unmatch, Report,
/// Block), the messages split by day separators (newest at the bottom) and the composer. A
/// fresh match shows suggested openers. The user's own typing goes out as `typing` frames, at
/// most one every 3 s.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    required this.conversationId,
    this.focusComposer = false,
    this.initialDraft,
    super.key,
  });

  final String conversationId;

  /// Opened from the match overlay: the composer starts focused.
  final bool focusComposer;

  /// A suggested opener to put in the composer (not sent).
  final String? initialDraft;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  late final _draft = TextEditingController(text: widget.initialDraft);
  late final ConversationsController _chats = ref.read(
    conversationsProvider.notifier,
  );
  late final _typing = TypingThrottle(
    send: (typing) => _chats.sendTyping(widget.conversationId, typing: typing),
  );

  @override
  void initState() {
    super.initState();
    _draft.addListener(_onDraftChanged);
    // Not during build: marking read changes provider state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _chats.setOpen(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _typing.dispose();
    _chats.setOpen(null);
    _draft.dispose();
    super.dispose();
  }

  String _lastDraft = '';

  /// Typed text (not a prefilled opener) tells the other person "typing…".
  void _onDraftChanged() {
    final text = _draft.text;
    if (text == _lastDraft) return; // selection or focus change only
    _lastDraft = text;
    _typing.update(typing: text.trim().isNotEmpty);
  }

  /// Sends; on failure says so and, for text, puts it back in the composer.
  Future<void> _guard(Future<void> send, {String? text}) async {
    _typing.update(typing: false);
    try {
      await send;
    } on Object catch (error) {
      if (!mounted) return;
      showOfflineToast(ref, error);
      if (text != null && _draft.text.isEmpty) _draft.text = text;
    }
  }

  Future<void> _menu(Conversation c) async {
    final choice = await showMeltBottomSheet<String>(
      context,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(children: [SheetTitle(c.other.name)]),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'View profile',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.user,
            onPressed: () => Navigator.of(sheet).pop('profile'),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Share desires',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.lock,
            onPressed: () => Navigator.of(sheet).pop('desires'),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Unmatch',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.userMinus,
            onPressed: () => Navigator.of(sheet).pop('unmatch'),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Report',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.alert,
            onPressed: () => Navigator.of(sheet).pop('report'),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Block',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.blocked,
            onPressed: () => Navigator.of(sheet).pop('block'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'profile') {
      await context.push(AppRoutes.profile(c.other.id));
      return;
    }
    if (choice == 'desires') {
      await showShareDesiresSheet(context, ref, c);
      return;
    }
    final bool left;
    if (choice == 'report') {
      left = await SafetyActions.report(context, ref, c.other);
    } else if (choice == 'block') {
      left = await SafetyActions.block(context, ref, c.other);
    } else {
      left = await SafetyActions.unmatch(context, ref, c.other);
    }
    if (left && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(conversationProvider(widget.conversationId));
    final colors = context.colors;
    if (c == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SubpageHeader(title: 'Chat', onBack: context.pop),
              const Expanded(
                child: EmptyState(
                  title: 'Conversation not found',
                  body: 'It may have been removed.',
                ),
              ),
            ],
          ),
        ),
      );
    }
    final messages = c.messages.reversed.toList();
    final now = ref.watch(clockProvider)();
    final inCommon = ref.watch(desiresInCommonProvider(c.id));
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MeltedHeader(
              seed: 13,
              child: _Header(conversation: c, onMenu: () => _menu(c)),
            ),
            if (inCommon != null && inCommon > 0)
              _InCommonHint(count: inCommon, onTap: () => _openTheirs(c)),
            Expanded(
              child: c.hasMessages || c.typing
                  ? ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(
                        MeltSpace.lg,
                        MeltSpace.md,
                        MeltSpace.lg,
                        MeltSpace.md,
                      ),
                      // The match header sits at the far (top) end of the history.
                      itemCount: messages.length + (c.typing ? 1 : 0) + 1,
                      itemBuilder: (context, i) {
                        if (i == messages.length + (c.typing ? 1 : 0)) {
                          return _MatchHeader(conversation: c, now: now);
                        }
                        if (c.typing && i == 0) {
                          return const Padding(
                            padding: EdgeInsets.only(top: MeltSpace.s6),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TypingIndicator(),
                            ),
                          );
                        }
                        final index = c.typing ? i - 1 : i;
                        final m = messages[index];
                        // Newest first: "next" in time is index - 1, "previous" index + 1.
                        final newer = index > 0 ? messages[index - 1] : null;
                        final older = index + 1 < messages.length
                            ? messages[index + 1]
                            : null;
                        final newDay =
                            older == null || !isSameDay(older.sentAt, m.sentAt);
                        final showTime =
                            newer == null ||
                            newer.fromMe != m.fromMe ||
                            newer.sentAt.difference(m.sentAt).inMinutes >= 5;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (newDay)
                              _DaySeparator(
                                label: formatDayLabel(m.sentAt, now),
                              ),
                            Padding(
                              padding: EdgeInsets.only(
                                top: showTime ? MeltSpace.s10 : MeltSpace.s2,
                              ),
                              child: m.kind == MessageKind.desiresShared
                                  ? _DesiresLine(
                                      message: m,
                                      name: c.other.name,
                                      onOpen: () => _openTheirs(c),
                                    )
                                  : MessageBubble(
                                      message: m,
                                      showTime: showTime,
                                      onOpen: () => _openOnce(c, m),
                                    ),
                            ),
                          ],
                        );
                      },
                    )
                  : _Intro(
                      conversation: c,
                      onPick: (text) => _draft.text = text,
                    ),
            ),
            Composer(
              controller: _draft,
              autofocus: widget.focusComposer,
              semanticLabel: 'Message ${c.other.name}',
              onSendText: (t) => _guard(_chats.sendText(c.id, t), text: t),
              onAttach: () => _attach(c),
              onSendVoice: (s) => _guard(_chats.sendVoice(c.id, s)),
            ),
          ],
        ),
      ),
    );
  }

  /// Photo or video, view once unless the user turned it off. The demo has no camera roll:
  /// the media is generated artwork.
  Future<void> _attach(Conversation c) async {
    final choice = await showAttachSheet(context);
    if (choice == null || !mounted) return;
    final seed = 300 + c.messages.length * 7;
    await _guard(
      choice.kind == MessageKind.video
          ? _chats.sendVideo(c.id, seed, 8, viewOnce: choice.viewOnce)
          : _chats.sendImage(c.id, seed, viewOnce: choice.viewOnce),
    );
  }

  bool _opening = false;

  /// Fetches a view-once photo or video (once) and shows it full screen.
  Future<void> _openOnce(Conversation c, Message m) async {
    if (_opening) return;
    _opening = true;
    try {
      final media = await _chats.openMedia(c.id, m.id);
      if (mounted) await showViewOnce(context, media);
    } on Object catch (error) {
      if (mounted) showOfflineToast(ref, error);
    } finally {
      _opening = false;
    }
  }

  /// Opens what the match shared, if they shared anything with the user.
  Future<void> _openTheirs(Conversation c) async {
    final SharedDesiresView view;
    try {
      final shared = await ref.read(sharedDesiresProvider(c.id).future);
      final mine = await ref.read(myDesiresProvider.future);
      view = (
        theirs: shared.theirs ?? const [],
        common: shared.inCommon(mine) == null
            ? const <String>{}
            : shared.visibleToThem(mine).intersection({...?shared.theirs}),
      );
    } on Object catch (error) {
      if (mounted) showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    if (view.theirs.isEmpty) {
      ref
          .read(toastControllerProvider)
          .show('${c.other.name} hasn\'t shared anything with you right now');
      return;
    }
    await showSharedDesiresViewer(
      context,
      name: c.other.name,
      tags: view.theirs,
      inCommon: view.common,
    );
  }
}

typedef SharedDesiresView = ({List<String> theirs, Set<String> common});

/// The top of every conversation: who this is and why you matched, so a short chat does not
/// open on a blank screen.
class _MatchHeader extends ConsumerWidget {
  const _MatchHeader({required this.conversation, required this.now});

  final Conversation conversation;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final other = conversation.other;
    final mine = ref.watch(sessionProvider).me?.interests ?? const <String>[];
    final shared = other.interests.where(mine.contains).toSet();
    final day = formatDayLabel(conversation.matchedAt, now);
    final when = day == 'Today' || day == 'Yesterday'
        ? day.toLowerCase()
        : 'on $day';
    return Padding(
      padding: const EdgeInsets.only(top: MeltSpace.xl, bottom: MeltSpace.md),
      child: Semantics(
        container: true,
        child: Column(
          children: [
            ExcludeSemantics(
              child: ProfileAvatar(profile: other, size: 72, ring: true),
            ),
            const SizedBox(height: MeltSpace.md),
            MeltText(
              'You matched with ${other.name}',
              variant: MeltTextVariant.romantic,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MeltSpace.xs),
            MeltText(
              shared.isEmpty
                  ? 'Matched $when.'
                  : 'Matched $when. ${bothLike(shared)}',
              variant: MeltTextVariant.small,
              color: colors.textSecondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// A centred date between two days of messages.
class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: MeltSpace.lg, bottom: MeltSpace.xs),
      child: Semantics(
        header: true,
        child: Center(
          child: MeltText(
            label,
            variant: MeltTextVariant.caption,
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// The system line for a desires share: "You shared some desires with Aria", or
/// "Aria shared some desires with you" with an Open button.
class _DesiresLine extends StatelessWidget {
  const _DesiresLine({
    required this.message,
    required this.name,
    required this.onOpen,
  });

  final Message message;
  final String name;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mine = message.fromMe;
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: MeltSpace.columnMax),
        padding: const EdgeInsets.fromLTRB(
          MeltSpace.md,
          MeltSpace.xs,
          MeltSpace.xs,
          MeltSpace.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: MeltRadius.xlAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MeltIcon(
              MeltIcons.lock,
              size: MeltIconSize.md,
              color: colors.wineText,
            ),
            const SizedBox(width: MeltSpace.sm),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: MeltSpace.sm),
                child: MeltText(
                  mine
                      ? 'You shared some desires with $name'
                      : '$name shared some desires with you',
                  variant: MeltTextVariant.small,
                  color: colors.textSecondary,
                ),
              ),
            ),
            if (!mine) ...[
              const SizedBox(width: MeltSpace.xs),
              MeltButton(
                label: 'Open',
                variant: MeltButtonVariant.ghost,
                size: MeltButtonSize.sm,
                semanticLabel: 'Open what $name shared',
                onPressed: onOpen,
              ),
            ] else
              const SizedBox(width: MeltSpace.sm),
          ],
        ),
      ),
    );
  }
}

/// "3 things in common": shown only when both people shared desires with each other.
class _InCommonHint extends StatelessWidget {
  const _InCommonHint({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = '$count ${count == 1 ? 'thing' : 'things'} in common';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeltSpace.lg,
        0,
        MeltSpace.lg,
        MeltSpace.sm,
      ),
      child: MeltPressable(
        semanticLabel: '$text. Open what they shared',
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: MeltSize.iconButton),
          padding: const EdgeInsets.symmetric(horizontal: MeltSpace.lg),
          decoration: ShapeDecoration(
            color: colors.lilac,
            shape: const MeltShapeBorder(MeltShape.organicPill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MeltIcon(
                MeltIcons.heart,
                size: MeltIconSize.md,
                color: colors.onLightAccent,
              ),
              const SizedBox(width: MeltSpace.sm),
              MeltText(
                text,
                variant: MeltTextVariant.bodyMedium,
                color: colors.onLightAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.conversation, required this.onMenu});

  final Conversation conversation;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final other = conversation.other;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      child: Row(
        children: [
          CircleIconButton(
            icon: MeltIcons.arrowLeft,
            semanticLabel: 'Back',
            tone: CircleButtonTone.soft,
            onPressed: context.pop,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MeltPressable(
              semanticLabel: 'Open ${other.name}\'s profile',
              onTap: () => context.push(AppRoutes.profile(other.id)),
              child: Row(
                children: [
                  ProfileAvatar(profile: other, size: 40),
                  const SizedBox(width: 10),
                  Flexible(
                    child: MeltText(
                      other.name,
                      variant: MeltTextVariant.large,
                      maxLines: 1,
                    ),
                  ),
                  if (other.verified) ...[
                    const SizedBox(width: 6),
                    const VerifiedBadge(size: 16),
                  ],
                ],
              ),
            ),
          ),
          CircleIconButton(
            icon: MeltIcons.more,
            semanticLabel: 'Chat options for ${other.name}',
            tone: CircleButtonTone.soft,
            onPressed: onMenu,
          ),
        ],
      ),
    );
  }
}

class _Intro extends ConsumerWidget {
  const _Intro({required this.conversation, required this.onPick});

  final Conversation conversation;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).me;
    final openers = me == null
        ? const <String>[]
        : matchOpeners(me, conversation.other);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProfileAvatar(profile: conversation.other, size: 96, ring: true),
            const SizedBox(height: 16),
            MeltText(
              'You matched with ${conversation.other.name}',
              variant: MeltTextVariant.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const MeltText(
              'Break the ice with one of these, or write your own.',
              variant: MeltTextVariant.muted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            for (final o in openers)
              Padding(
                padding: const EdgeInsets.only(bottom: MeltSpace.sm),
                child: MeltChip(label: o, onTap: () => onPick(o)),
              ),
          ],
        ),
      ),
    );
  }
}

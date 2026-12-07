import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/chat_providers.dart';
import '../../app/providers/clock_provider.dart';
import '../../app/router/app_routes.dart';
import '../../core/utils/chat_time.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/message.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/brand/melt_drips.dart';

/// Chats tab: a row of new matches to say hello to, then the conversations, latest first.
class ChatsScreen extends ConsumerWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversationsProvider);
    final fresh = [
      for (final c in state.items)
        if (!c.hasMessages) c,
    ];
    final active = [
      for (final c in state.items)
        if (c.hasMessages) c,
    ];
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MeltedHeader(
              seed: 12,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: MeltText('Messages', variant: MeltTextVariant.h2),
              ),
            ),
            Expanded(
              child: state.loading && state.items.isEmpty
                  ? const _ListSkeleton()
                  : state.items.isEmpty
                  ? EmptyState(
                      icon: MeltIcons.chat,
                      title: 'No conversations yet',
                      body:
                          'Match with someone and your chats will appear here.',
                      actionLabel: 'Go to Discover',
                      onAction: () => context.go(AppRoutes.discover),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        const SizedBox(height: MeltSpace.lg),
                        if (fresh.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
                            child: SectionLabel('New matches'),
                          ),
                          // Sized by its content, so a large text size never clips the names.
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final (i, c) in fresh.indexed) ...[
                                  if (i > 0) const SizedBox(width: 16),
                                  _NewMatch(conversation: c),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (active.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
                            child: SectionLabel('Conversations'),
                          ),
                          for (final c in active)
                            _ConversationTile(conversation: c),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewMatch extends StatelessWidget {
  const _NewMatch({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    return MeltPressable(
      semanticLabel: 'New match ${conversation.other.name}',
      onTap: () => context.push(AppRoutes.chat(conversation.id)),
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            ProfileAvatar(profile: conversation.other, size: 64, ring: true),
            const SizedBox(height: 6),
            MeltText(
              conversation.other.name,
              variant: MeltTextVariant.small,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({required this.conversation});

  final Conversation conversation;

  String get _preview {
    final last = conversation.last!;
    final prefix = last.fromMe ? 'You: ' : '';
    return switch (last.kind) {
      MessageKind.text => '$prefix${last.text}',
      MessageKind.image when last.viewOnce => '${prefix}View-once photo',
      MessageKind.image => '${prefix}Sent a photo',
      MessageKind.video when last.viewOnce => '${prefix}View-once video',
      MessageKind.video => '${prefix}Sent a video',
      MessageKind.voice => '${prefix}Voice message',
      MessageKind.desiresShared =>
        last.fromMe
            ? 'You shared some desires'
            : '${conversation.other.name} shared some desires with you',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final unread = conversation.unread > 0;
    final last = conversation.last!;
    return MeltPressable(
      semanticLabel:
          '${conversation.other.name}, ${unread ? '${conversation.unread} unread, ' : ''}$_preview',
      onTap: () => context.push(AppRoutes.chat(conversation.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            ProfileAvatar(profile: conversation.other, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MeltText(
                    conversation.other.name,
                    variant: MeltTextVariant.large,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  conversation.typing
                      ? MeltText(
                          'typing…',
                          variant: MeltTextVariant.small,
                          color: colors.primaryText,
                        )
                      : MeltText(
                          _preview,
                          variant: MeltTextVariant.muted,
                          maxLines: 1,
                          color: unread ? colors.foreground : null,
                        ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MeltText(
                  formatChatTime(last.sentAt, ref.watch(clockProvider)()),
                  variant: MeltTextVariant.listDescription,
                ),
                const SizedBox(height: 6),
                if (unread)
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: colors.wine,
                      borderRadius: MeltRadius.fullAll,
                    ),
                    alignment: Alignment.center,
                    child: ExcludeSemantics(
                      child: MeltText(
                        '${conversation.unread}',
                        variant: MeltTextVariant.badge,
                        color: colors.onWine,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < 5; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Row(
              children: [
                Skeleton(width: 56, height: 56, radius: 28),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 120, height: 14),
                      SizedBox(height: 8),
                      Skeleton(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

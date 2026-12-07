import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/chat_providers.dart';
import '../../app/providers/discover_providers.dart';
import '../../app/providers/profile_lookup_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/swipe.dart';
import '../../shared/widgets/interest_chips.dart';
import '../../shared/widgets/like_button.dart';
import '../../shared/widgets/photo_carousel.dart';
import '../../shared/widgets/verified_badge.dart';
import '../chat/safety_actions.dart';
import 'feed_card.dart';

/// Full profile of one person: photo pager (the cover flies in from the feed card), basics, bio
/// and interests (shared ones highlighted). When the person is still in the user's feed, the
/// Like button floats at the bottom.
class ProfileDetailScreen extends ConsumerWidget {
  const ProfileDetailScreen({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileByIdProvider(profileId));
    if (profile == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SubpageHeader(title: 'Profile', onBack: context.pop),
              const Expanded(
                child: EmptyState(
                  title: 'Profile not found',
                  body: 'This person may have left the app.',
                ),
              ),
            ],
          ),
        ),
      );
    }
    final colors = context.colors;
    final me = ref.watch(sessionProvider).me;
    final isMe = me?.id == profile.id;
    final discover = ref.watch(discoverProvider);
    final inDeck = !isMe && discover.deck.any((p) => p.id == profile.id);
    final liked = discover.liked.contains(profile.id);
    final shared = {...profile.interests}.intersection({...?me?.interests});
    final height = MediaQuery.sizeOf(context).width * 1.2;

    return Scaffold(
      backgroundColor: colors.background,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(
              bottom: inDeck ? MeltSpace.xl5 * 2.5 : MeltSpace.xl3,
            ),
            children: [
              SizedBox(
                height: height,
                child: Hero(
                  tag: profileHeroTag(profile.id),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(MeltRadius.xxl),
                    ),
                    child: PhotoCarousel(photos: profile.photos),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MeltSpace.xl2,
                  MeltSpace.xl,
                  MeltSpace.xl2,
                  0,
                ),
                child: _Facts(profile: profile, shared: shared),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                MeltSpace.md,
                MeltSpace.md,
                MeltSpace.md,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: MeltIcons.arrowLeft,
                    semanticLabel: 'Back',
                    tone: CircleButtonTone.ink,
                    onPressed: context.pop,
                  ),
                  const Spacer(),
                  if (!isMe)
                    CircleIconButton(
                      icon: MeltIcons.more,
                      semanticLabel: 'More options for ${profile.name}',
                      tone: CircleButtonTone.ink,
                      onPressed: () => _more(context, ref, profile),
                    ),
                ],
              ),
            ),
          ),
          if (inDeck)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.background.withValues(alpha: 0),
                      colors.background,
                    ],
                    stops: const [0, 0.35],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MeltSpace.xl,
                      MeltSpace.xl3,
                      MeltSpace.xl,
                      MeltSpace.lg,
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: LikeButton(
                        name: profile.name,
                        liked: liked,
                        onPressed: () => _like(context, ref, profile),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _like(BuildContext context, WidgetRef ref, Profile profile) {
    MeltHapticsScope.of(context).play(MeltHaptic.success);
    ref.read(discoverProvider.notifier).swipe(profile, SwipeAction.like);
    context.pop();
  }

  Future<void> _more(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    final matched =
        ref.read(conversationsProvider.notifier).byProfile(profile.id) != null;
    final choice = await showMeltBottomSheet<String>(
      context,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(children: [SheetTitle(profile.name)]),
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
          if (matched) ...[
            const SizedBox(height: MeltSpace.sm),
            MeltButton(
              label: 'Unmatch',
              variant: MeltButtonVariant.destructive,
              leadingIcon: MeltIcons.userMinus,
              onPressed: () => Navigator.of(sheet).pop('unmatch'),
            ),
          ],
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    final bool left;
    if (choice == 'report') {
      left = await SafetyActions.report(context, ref, profile);
    } else if (choice == 'block') {
      left = await SafetyActions.block(context, ref, profile);
    } else {
      left = await SafetyActions.unmatch(context, ref, profile);
    }
    if (left && context.mounted) context.pop();
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.profile, required this.shared});

  final Profile profile;
  final Set<String> shared;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: MeltText(
                '${profile.name}, ${profile.age}',
                variant: MeltTextVariant.headlineLarge,
                maxLines: 2,
              ),
            ),
            if (profile.verified) ...[
              const SizedBox(width: MeltSpace.s10),
              const VerifiedBadge(),
            ],
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        if (profile.bio.isNotEmpty) ...[
          const SectionLabel('About'),
          const SizedBox(height: MeltSpace.sm),
          MeltText(profile.bio, variant: MeltTextVariant.bodyLarge),
          const SizedBox(height: MeltSpace.xl2),
        ],
        ...basicsSection(context, profile),
        if (profile.interests.isNotEmpty) ...[
          const SectionLabel('Interests'),
          const SizedBox(height: MeltSpace.s10),
          InterestChips(interests: profile.interests, highlight: shared),
          if (shared.isNotEmpty) ...[
            const SizedBox(height: MeltSpace.s10),
            MeltText(
              bothLike(shared),
              variant: MeltTextVariant.small,
              color: colors.primaryText,
            ),
          ],
        ],
      ],
    );
  }
}

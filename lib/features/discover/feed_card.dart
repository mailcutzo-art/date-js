import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/profile.dart';
import '../../shared/widgets/interest_chips.dart';
import '../../shared/widgets/like_button.dart';
import '../../shared/widgets/looking_for_badge.dart';
import '../../shared/widgets/photo_art.dart';
import '../../shared/widgets/profile_photo_card.dart';
import '../../shared/widgets/verified_badge.dart';

/// Hero tag shared by a feed card's cover photo and the full-screen profile.
Object profileHeroTag(String profileId) => 'profile-photo-$profileId';

/// One person in the Discover feed. The card is a two-page horizontal pager: the photo card,
/// and the details panel that slides in from the right. Vertical scrolling of the feed keeps
/// working; the sideways swipe only wins after a clear horizontal drag.
///
/// Like is always on the card. Tapping it plays a short heart burst (nothing under reduced
/// motion) and a haptic, turns the button into "Liked", and calls [onLike] (the feed then moves
/// on). Ignoring someone is just scrolling past.
class FeedCard extends StatefulWidget {
  const FeedCard({
    required this.profile,
    required this.liked,
    required this.onLike,
    required this.onMenu,
    this.shared = const {},
    this.showHint = false,
    this.onSuperLike,
    this.onOpenProfile,
    this.onDetailsOpened,
    super.key,
  });

  final Profile profile;
  final bool liked;
  final Set<String> shared;

  /// Shows the "More ›" hint (first cards only, until used).
  final bool showHint;
  final VoidCallback onLike;

  /// Null hides the super like button.
  final VoidCallback? onSuperLike;

  /// The ⋯ menu: Not for me, Report, Block.
  final VoidCallback onMenu;

  /// Tapping the name: the full-screen profile.
  final VoidCallback? onOpenProfile;
  final VoidCallback? onDetailsOpened;

  @override
  State<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<FeedCard>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: MeltMotion.celebration,
  );
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _like() {
    if (widget.liked) return;
    MeltHapticsScope.of(context).play(MeltHaptic.success);
    if (!MediaQuery.disableAnimationsOf(context)) _burst.forward(from: 0);
    widget.onLike();
  }

  Future<void> _showPage(int page) async {
    final duration = MeltMotion.of(context, MeltMotion.pageTransition);
    if (duration == Duration.zero) {
      _pages.jumpToPage(page); // reduced motion
      return;
    }
    await _pages.animateToPage(
      page,
      duration: duration,
      curve: MeltMotion.smooth,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeltSpace.md,
        0,
        MeltSpace.md,
        MeltSpace.md,
      ),
      child: Stack(
        children: [
          PageView(
            controller: _pages,
            onPageChanged: (i) {
              setState(() => _page = i);
              if (i == 1) widget.onDetailsOpened?.call();
            },
            children: [
              _photoPage(p),
              Semantics(
                explicitChildNodes: true,
                child: _DetailsPanel(
                  profile: p,
                  shared: widget.shared,
                  liked: widget.liked,
                  onBack: () => _showPage(0),
                  onLike: _like,
                  onMenu: widget.onMenu,
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(child: _HeartBurst(animation: _burst)),
          ),
        ],
      ),
    );
  }

  Widget _photoPage(Profile p) {
    final colors = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        ProfilePhotoCard(
          profile: p,
          shared: widget.shared,
          heroTag: profileHeroTag(p.id),
          onNameTap: widget.onOpenProfile,
          topTrailing: CircleIconButton(
            icon: MeltIcons.more,
            semanticLabel: 'More options for ${p.name}',
            tone: CircleButtonTone.ink,
            onPressed: widget.onMenu,
          ),
          actions: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (widget.onSuperLike != null && !widget.liked) ...[
                MeltIconButton(
                  icon: MeltIcons.spark,
                  semanticLabel: 'Super like ${p.name}',
                  variant: MeltButtonVariant.denim,
                  shape: MeltShape.abstractSpark,
                  size: MeltSize.iconButton,
                  iconSize: MeltIconSize.xl,
                  onPressed: widget.onSuperLike,
                ),
                const SizedBox(height: MeltSpace.md),
              ],
              LikeButton(name: p.name, liked: widget.liked, onPressed: _like),
            ],
          ),
        ),
        if (widget.showHint && _page == 0)
          Align(
            alignment: const Alignment(1, -0.2),
            child: MeltPressable(
              semanticLabel: 'More about ${p.name}',
              onTap: () => _showPage(1),
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: MeltSize.iconButton,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: MeltSpace.md),
                  margin: const EdgeInsets.only(right: MeltSpace.sm),
                  decoration: ShapeDecoration(
                    color: colors.cream,
                    shape: const MeltShapeBorder(MeltShape.organicPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MeltText(
                        'More',
                        variant: MeltTextVariant.caption,
                        color: colors.onLightAccent,
                      ),
                      MeltIcon(
                        MeltIcons.forward,
                        size: MeltIconSize.md,
                        color: colors.onLightAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The second page: everything about the person, on its own scroll.
class _DetailsPanel extends StatelessWidget {
  const _DetailsPanel({
    required this.profile,
    required this.shared,
    required this.liked,
    required this.onBack,
    required this.onLike,
    required this.onMenu,
  });

  final Profile profile;
  final Set<String> shared;
  final bool liked;
  final VoidCallback onBack;
  final VoidCallback onLike;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final p = profile;
    return MeltCard(
      color: colors.surfaceElevated,
      bordered: false,
      padding: EdgeInsets.zero,
      radius: MeltRadius.xxlAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MeltSpace.sm,
              MeltSpace.sm,
              MeltSpace.lg,
              0,
            ),
            child: Row(
              children: [
                CircleIconButton(
                  icon: MeltIcons.arrowLeft,
                  semanticLabel: 'Back to ${p.name}\'s photos',
                  tone: CircleButtonTone.soft,
                  onPressed: onBack,
                ),
                const SizedBox(width: MeltSpace.sm),
                Flexible(
                  child: MeltText(
                    '${p.name}, ${p.age}',
                    variant: MeltTextVariant.titleLarge,
                    maxLines: 1,
                  ),
                ),
                if (p.verified) ...[
                  const SizedBox(width: MeltSpace.sm),
                  const VerifiedBadge(),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                MeltSpace.xl,
                MeltSpace.md,
                MeltSpace.xl,
                MeltSpace.lg,
              ),
              children: [
                if (p.bio.isNotEmpty) ...[
                  const SectionLabel('About'),
                  const SizedBox(height: MeltSpace.sm),
                  MeltText(p.bio, variant: MeltTextVariant.bodyLarge),
                  const SizedBox(height: MeltSpace.xl),
                ],
                ...basicsSection(context, p),
                if (p.interests.isNotEmpty) ...[
                  const SectionLabel('Interests'),
                  const SizedBox(height: MeltSpace.s10),
                  InterestChips(interests: p.interests, highlight: shared),
                  if (shared.isNotEmpty) ...[
                    const SizedBox(height: MeltSpace.s10),
                    MeltText(
                      bothLike(shared),
                      variant: MeltTextVariant.small,
                      color: colors.primaryText,
                    ),
                  ],
                  const SizedBox(height: MeltSpace.xl),
                ],
                if (p.photos.length > 1) ...[
                  const SectionLabel('More photos'),
                  const SizedBox(height: MeltSpace.s10),
                  for (final photo in p.photos.skip(1)) ...[
                    AspectRatio(
                      aspectRatio: 4 / 5,
                      child: ClipRRect(
                        borderRadius: MeltRadius.xlAll,
                        child: PhotoArt(seed: photo.seed),
                      ),
                    ),
                    const SizedBox(height: MeltSpace.md),
                  ],
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MeltSpace.lg,
              MeltSpace.sm,
              MeltSpace.lg,
              MeltSpace.lg,
            ),
            child: Row(
              children: [
                CircleIconButton(
                  icon: MeltIcons.more,
                  semanticLabel: 'More options for ${p.name}',
                  tone: CircleButtonTone.soft,
                  onPressed: onMenu,
                ),
                const Spacer(),
                LikeButton(name: p.name, liked: liked, onPressed: onLike),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "You both like Hiking and Coffee." for the [shared] interests.
String bothLike(Set<String> shared) {
  final list = shared.toList();
  if (list.length == 1) return 'You both like ${list.first}.';
  final head = list.take(list.length - 1).join(', ');
  return 'You both like $head and ${list.last}.';
}

/// The "Basics" rows (height, job, gender and pronouns if shown, looking for).
List<Widget> basicsSection(BuildContext context, Profile p) {
  final facts = <(MeltIcons, String)>[
    if (p.heightCm != null) (MeltIcons.up, '${p.heightCm} cm'),
    if (p.job != null && p.job!.isNotEmpty) (MeltIcons.user, p.job!),
    if (p.showGender)
      (
        MeltIcons.userCircle,
        [p.genderLabel, if (p.pronouns != null) p.pronouns!].join(' · '),
      ),
    if (p.city.isNotEmpty || p.distanceKm > 0)
      (
        MeltIcons.pin,
        [
          if (p.city.isNotEmpty) p.city,
          if (p.distanceKm > 0) '${p.distanceKm} km away',
        ].join(' · '),
      ),
  ];
  if (facts.isEmpty && p.lookingFor == null) return const [];
  final colors = context.colors;
  return [
    const SectionLabel('Basics'),
    const SizedBox(height: MeltSpace.s10),
    if (p.lookingFor != null) ...[
      Align(
        alignment: Alignment.centerLeft,
        child: LookingForBadge(value: p.lookingFor!),
      ),
      const SizedBox(height: MeltSpace.sm),
    ],
    for (final (icon, text) in facts)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: MeltSpace.xs),
        child: Row(
          children: [
            MeltIcon(icon, size: MeltIconSize.md, color: colors.textSecondary),
            const SizedBox(width: MeltSpace.sm),
            Expanded(
              child: MeltText(
                text,
                variant: MeltTextVariant.bodyMedium,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    const SizedBox(height: MeltSpace.xl),
  ];
}

/// A heart that pops and fades over the card after a like.
class _HeartBurst extends StatelessWidget {
  const _HeartBurst({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        if (t == 0 || t == 1) return const SizedBox.shrink();
        final scale = Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0));
        final opacity =
            1 - Curves.easeIn.transform(((t - 0.45) / 0.55).clamp(0.0, 1.0));
        return Center(
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: 0.5 + scale * 0.8,
              child: Container(
                width: 132,
                height: 132,
                decoration: ShapeDecoration(
                  color: colors.wine,
                  shape: const MeltShapeBorder(MeltShape.softBlob),
                ),
                alignment: Alignment.center,
                child: MeltIcon(
                  MeltIcons.heart,
                  size: 64,
                  color: colors.onWine,
                  strokeWidth: 2.4,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

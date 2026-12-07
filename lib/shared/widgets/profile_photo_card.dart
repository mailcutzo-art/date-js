import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/profile.dart';
import 'interest_chips.dart';
import 'looking_for_badge.dart';
import 'photo_art.dart';
import 'verified_badge.dart';

/// Most interests on the photo; the rest are on the details page.
const int kCardInterests = 3;

/// The photo side of a profile in the feed (and the setup preview): the cover fills the card,
/// which ends in an organic soft-blob edge. Photo dots sit on top; tapping the left or right
/// edge steps through the photos. A scrim at the bottom carries the name and age, the verified
/// badge, the "Looking for" badge, city · distance and up to three interests (shared ones in
/// Lilac). [actions] sits at the bottom right, [topTrailing] at the top right.
class ProfilePhotoCard extends StatefulWidget {
  const ProfilePhotoCard({
    required this.profile,
    this.shared = const {},
    this.onNameTap,
    this.actions,
    this.topTrailing,
    this.heroTag,
    this.interactive = true,
    super.key,
  });

  final Profile profile;

  /// Interests the viewer shares with this person.
  final Set<String> shared;
  final VoidCallback? onNameTap;
  final Widget? actions;
  final Widget? topTrailing;

  /// Hero tag of the cover photo (the full-screen profile flies from it).
  final Object? heroTag;

  /// False for a static preview: no photo taps.
  final bool interactive;

  @override
  State<ProfilePhotoCard> createState() => _ProfilePhotoCardState();
}

class _ProfilePhotoCardState extends State<ProfilePhotoCard> {
  int _index = 0;

  void _step(int delta) {
    final count = widget.profile.photos.length;
    final next = (_index + delta).clamp(0, count - 1);
    if (next != _index) setState(() => _index = next);
  }

  /// Shared interests first, then the rest, up to [kCardInterests].
  List<String> get _interests {
    final all = widget.profile.interests;
    return [
      ...all.where(widget.shared.contains),
      ...all.where((i) => !widget.shared.contains(i)),
    ].take(kCardInterests).toList();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final photos = profile.photos;
    final photo = photos.isEmpty
        ? null
        : photos[_index.clamp(0, photos.length - 1)];
    Widget art = photo == null
        ? ColoredBox(color: context.colors.surfaceElevated)
        : AnimatedSwitcher(
            duration: MeltMotion.of(context, MeltMotion.button),
            child: PhotoArt(key: ValueKey(photo.id), seed: photo.seed),
          );
    if (widget.heroTag != null && _index == 0) {
      art = Hero(tag: widget.heroTag!, child: art);
    }
    // Text over the photo always uses the dark roles, whatever the app theme.
    return Theme(
      data: MeltThemeData.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          return ClipPath(
            clipper: const SoftBlobBottomClipper(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                art,
                if (widget.interactive && photos.length > 1)
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Previous photo',
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () => _step(-1),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Next photo',
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () => _step(1),
                          ),
                        ),
                      ),
                    ],
                  ),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors.background.withValues(alpha: 0.55),
                          colors.background.withValues(alpha: 0),
                          colors.background.withValues(alpha: 0),
                          colors.background.withValues(alpha: 0.92),
                        ],
                        stops: const [0, 0.18, 0.45, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: MeltSpace.md,
                  child: _PhotoDots(count: photos.length, index: _index),
                ),
                if (widget.topTrailing != null)
                  Positioned(
                    right: MeltSpace.sm,
                    top: MeltSpace.xl2,
                    child: widget.topTrailing!,
                  ),
                Positioned(
                  left: MeltSpace.xl,
                  right: MeltSpace.lg,
                  bottom: MeltSpace.xl3,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _info(colors)),
                      if (widget.actions != null) ...[
                        const SizedBox(width: MeltSpace.md),
                        widget.actions!,
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _info(MeltColors colors) {
    final p = widget.profile;
    final place = [
      if (p.city.isNotEmpty) p.city,
      if (p.distanceKm > 0) '${p.distanceKm} km away',
    ].join(' · ');
    final name = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: MeltText(
            '${p.name}, ${p.age}',
            variant: MeltTextVariant.headlineMedium,
            color: colors.textPrimary,
            maxLines: 1,
          ),
        ),
        if (p.verified) ...[
          const SizedBox(width: MeltSpace.sm),
          const VerifiedBadge(),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (p.lookingFor != null) ...[
          LookingForBadge(value: p.lookingFor!),
          const SizedBox(height: MeltSpace.sm),
        ],
        if (widget.onNameTap == null)
          name
        else
          MeltPressable(
            semanticLabel: 'Open ${p.name}\'s full profile',
            onTap: widget.onNameTap,
            child: ExcludeSemantics(child: name),
          ),
        if (place.isNotEmpty) ...[
          const SizedBox(height: MeltSpace.xs),
          MeltText(
            place,
            variant: MeltTextVariant.bodyMedium,
            color: colors.textSecondary,
            maxLines: 1,
          ),
        ],
        if (_interests.isNotEmpty) ...[
          const SizedBox(height: MeltSpace.md),
          Wrap(
            spacing: MeltSpace.s6,
            runSpacing: MeltSpace.s6,
            children: [
              for (final i in _interests)
                InterestTag(
                  label: i,
                  highlighted: widget.shared.contains(i),
                  onDark: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PhotoDots extends StatelessWidget {
  const _PhotoDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (count <= 1) return const SizedBox.shrink();
    final colors = context.colors;
    return Semantics(
      label: 'Photo ${index + 1} of $count',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: MeltMotion.of(context, MeltMotion.button),
                margin: const EdgeInsets.symmetric(horizontal: MeltSpace.s2),
                width: i == index ? MeltSpace.lg : MeltSpace.s6,
                height: MeltSpace.s6,
                decoration: BoxDecoration(
                  color: colors.textPrimary.withValues(
                    alpha: i == index ? 0.95 : 0.45,
                  ),
                  borderRadius: MeltRadius.fullAll,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rounded top corners, and a soft-blob bottom: uneven corner radii joined by a gentle wave,
/// so the card ends in an organic edge instead of a straight line.
class SoftBlobBottomClipper extends CustomClipper<Path> {
  const SoftBlobBottomClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const top = MeltRadius.xxl;
    final left = (w * 0.16).clamp(28.0, 64.0);
    final right = (w * 0.11).clamp(22.0, 48.0);
    final wave = (h * 0.012).clamp(3.0, 9.0);
    return Path()
      ..moveTo(0, top)
      ..quadraticBezierTo(0, 0, top, 0)
      ..lineTo(w - top, 0)
      ..quadraticBezierTo(w, 0, w, top)
      ..lineTo(w, h - right)
      ..cubicTo(w, h - right * 0.2, w - right * 0.4, h, w - right * 1.2, h)
      ..cubicTo(
        w * 0.66,
        h - wave * 2.2,
        w * 0.36,
        h + wave * 0.6,
        left * 1.15,
        h - wave,
      )
      ..cubicTo(left * 0.35, h - wave * 1.4, 0, h - left * 0.35, 0, h - left)
      ..close();
  }

  @override
  bool shouldReclip(SoftBlobBottomClipper oldClipper) => false;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/session_providers.dart';
import '../../app/router/app_routes.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/profile.dart';
import '../../shared/brand/brand.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/settings_tile.dart';
import '../../shared/widgets/verified_badge.dart';

/// Profile tab: your card, the Premium upsell and the way into settings.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final me = session.me;
    final colors = context.colors;
    if (me == null) return const SizedBox.shrink();
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MeltedHeader(
              seed: 3,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: MeltText('Profile', variant: MeltTextVariant.h2),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ProfileAvatar(profile: me, size: 120, ring: true),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: CircleIconButton(
                            icon: MeltIcons.pencil,
                            semanticLabel: 'Edit profile',
                            diameter: 38,
                            iconSize: 17,
                            onPressed: () =>
                                context.push(AppRoutes.editProfile),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MeltText(
                        '${me.name}, ${me.age}',
                        variant: MeltTextVariant.h2,
                      ),
                      if (me.verified) ...[
                        const SizedBox(width: 8),
                        const VerifiedBadge(size: 20),
                      ],
                      if (session.premium) ...[
                        const SizedBox(width: 8),
                        const MeltBadge(text: 'Premium', small: true),
                      ],
                    ],
                  ),
                  if (me.city.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    MeltText(
                      me.city,
                      variant: MeltTextVariant.muted,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (profileStrength(me).missing.isNotEmpty) ...[
                    _StrengthCard(
                      me: me,
                      onTap: () => context.push(AppRoutes.editProfile),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!session.premium) ...[
                    _PremiumCard(onTap: () => context.push(AppRoutes.premium)),
                    const SizedBox(height: 24),
                  ],
                  SettingsSection(
                    title: 'Your account',
                    children: [
                      SettingsTile(
                        icon: MeltIcons.pencil,
                        title: 'Edit profile',
                        onTap: () => context.push(AppRoutes.editProfile),
                      ),
                      SettingsTile(
                        icon: MeltIcons.lock,
                        title: 'Privacy and safety',
                        onTap: () => context.push(AppRoutes.privacy),
                      ),
                      SettingsTile(
                        icon: MeltIcons.settings,
                        title: 'Settings',
                        onTap: () => context.push(AppRoutes.settings),
                      ),
                    ],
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

/// How complete a profile is: the share of [ProfileStrength.checks] that pass, and what is
/// still missing, most useful first.
typedef ProfileStrength = ({double score, List<String> missing});

ProfileStrength profileStrength(Profile me) {
  final checks = <(bool, String)>[
    (
      me.photos.length >= 4,
      'Add ${4 - me.photos.length} more photo${4 - me.photos.length == 1 ? '' : 's'}',
    ),
    (me.bio.trim().length >= 20, 'Write a longer bio'),
    (me.interests.length >= 3, 'Pick a few more interests'),
    (me.lookingFor != null, 'Say what you\'re looking for'),
    (me.job != null && me.job!.trim().isNotEmpty, 'Add your job'),
    (me.heightCm != null, 'Add your height'),
  ];
  final missing = [
    for (final (ok, hint) in checks)
      if (!ok) hint,
  ];
  return (
    score: (checks.length - missing.length) / checks.length,
    missing: missing,
  );
}

/// "Profile strength 50%": a bar and the next thing to add. Opens Edit profile.
class _StrengthCard extends StatelessWidget {
  const _StrengthCard({required this.me, required this.onTap});

  final Profile me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = profileStrength(me);
    final percent = (s.score * 100).round();
    final more = s.missing.length - 1;
    return MeltCard(
      padding: const EdgeInsets.all(MeltSpace.lg),
      onTap: onTap,
      child: Semantics(
        container: true,
        label:
            'Profile strength $percent percent. Next: ${s.missing.first}. Opens Edit profile.',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: MeltText(
                      'Profile strength',
                      variant: MeltTextVariant.cardTitle,
                    ),
                  ),
                  MeltText(
                    '$percent%',
                    variant: MeltTextVariant.buttonSmall,
                    color: colors.primaryText,
                  ),
                ],
              ),
              const SizedBox(height: MeltSpace.s10),
              MeltProgressBar(progress: s.score, height: 8),
              const SizedBox(height: MeltSpace.md),
              Row(
                children: [
                  MeltIcon(
                    MeltIcons.addCircle,
                    size: MeltIconSize.base,
                    color: colors.primaryText,
                  ),
                  const SizedBox(width: MeltSpace.sm),
                  Expanded(
                    child: MeltText(
                      more > 0
                          ? '${s.missing.first}, and $more more'
                          : s.missing.first,
                      variant: MeltTextVariant.small,
                    ),
                  ),
                  MeltIcon(
                    MeltIcons.forward,
                    size: MeltIconSize.base,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mini poster: brand waves, the pitch on a black tag and a crown on a cream starburst.
class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MeltPressable(
      onTap: onTap,
      semanticLabel: 'Go Premium',
      // The poster melts off its lower edge, like the paywall's.
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MeltRadius.xxl),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: ClipPath(
                clipper: MeltDripClipper(seed: 3, drips: 5, extent: 30),
                child: MeltedLayers(seed: 3),
              ),
            ),
            const Positioned(
              right: -26,
              top: -14,
              child: Starburst(
                size: 124,
                child: CrownDoodle(size: 48, angle: -0.12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 92, 40),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(
                  color: context.colors.drawer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MeltText(
                      'Go Premium',
                      variant: MeltTextVariant.posterSmall,
                    ),
                    const SizedBox(height: 4),
                    MeltText(
                      'See who likes you, get more Super Likes and browse privately.',
                      variant: MeltTextVariant.cardDescription,
                      color: context.colors.textSecondary,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

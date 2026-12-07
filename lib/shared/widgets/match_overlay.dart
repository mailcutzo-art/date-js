import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../brand/melt_drips.dart';
import '../../domain/models/profile.dart';
import 'profile_avatar.dart';

/// What the user picked on the "It's a match" screen.
enum MatchChoice { message, keepExploring }

/// The overlay's answer: [opener] is the suggested first line the user tapped, if any (it goes
/// into the chat composer, unsent).
class MatchResult {
  const MatchResult(this.choice, {this.opener});

  final MatchChoice choice;
  final String? opener;
}

/// Three suggested first lines for a match with [other], built from the interests both share
/// (generic ones fill the gaps).
List<String> matchOpeners(Profile me, Profile other) {
  final shared = [
    for (final i in other.interests)
      if (me.interests.contains(i)) i,
  ];
  final templates = <String Function(String)>[
    (i) => 'You\'re into $i too? What got you started?',
    (i) => 'Best $i spot around here. Go!',
    (i) => '$i this weekend, or is that too forward?',
  ];
  final generic = [
    'Hi ${other.name}! How\'s your week going?',
    'What\'s the story behind your first photo?',
    'What made you smile today?',
  ];
  return [
    for (var n = 0; n < 3; n++)
      n < shared.length ? templates[n](shared[n]) : generic[n],
  ];
}

/// Shows the full-screen match celebration and returns what the user picked.
Future<MatchResult> showMatchOverlay(
  BuildContext context, {
  required Profile me,
  required Profile other,
}) async {
  final result = await showGeneralDialog<MatchResult>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'It\'s a match',
    barrierColor: MeltPalette.dialogBackdrop,
    transitionDuration: MeltMotion.of(context, MeltMotion.stageIn),
    pageBuilder: (context, _, _) => MatchOverlay(me: me, other: other),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  return result ?? const MatchResult(MatchChoice.keepExploring);
}

/// Deep Purple celebration: the two avatars meet inside a scalloped bloom, confetti falls, and
/// "It's a match" appears in the romantic serif. Under reduced motion everything is shown at
/// once and nothing moves.
class MatchOverlay extends StatefulWidget {
  const MatchOverlay({required this.me, required this.other, super.key});

  final Profile me;
  final Profile other;

  @override
  State<MatchOverlay> createState() => _MatchOverlayState();
}

class _MatchOverlayState extends State<MatchOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: MeltMotion.celebration * 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) MeltHapticsScope.of(context).play(MeltHaptic.success);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _close(MatchResult result) => Navigator.of(context).pop(result);

  @override
  Widget build(BuildContext context) {
    final slide = CurvedAnimation(
      parent: _c,
      curve: const Interval(0, 0.55, curve: Curves.easeOutBack),
    );
    final pop = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.45, 0.8, curve: Curves.elasticOut),
    );
    final fade = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.55, 1, curve: Curves.easeOut),
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    final openers = matchOpeners(widget.me, widget.other);
    // The celebration is always on Deep Purple, whatever the theme.
    return Theme(
      data: MeltThemeData.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          return Material(
            color: colors.primaryDeep,
            child: Stack(
              children: [
                // Wine melting down from the top: the celebration's melted frame.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 190,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: MeltMotion.of(
                      context,
                      const Duration(milliseconds: 1600),
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (context, stretch, _) => MeltDrips(
                      color: colors.wine.withValues(alpha: 0.55),
                      seed: 23,
                      drips: 6,
                      baseline: 0.2,
                      stretch: stretch,
                    ),
                  ),
                ),
                SafeArea(
                  child: Stack(
                    children: [
                      if (!reduced)
                        const Positioned.fill(
                          child: IgnorePointer(child: Confetti(trigger: 1)),
                        ),
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(MeltSpace.xl2),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: MeltSpace.columnMax,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _Bloom(
                                  me: widget.me,
                                  other: widget.other,
                                  slide: slide,
                                  pop: pop,
                                ),
                                const SizedBox(height: MeltSpace.xl2),
                                FadeTransition(
                                  opacity: fade,
                                  child: Column(
                                    children: [
                                      Semantics(
                                        header: true,
                                        liveRegion: true,
                                        child: MeltText(
                                          'It\'s a match',
                                          variant: MeltTextVariant.romantic,
                                          color: colors.foreground,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      const SizedBox(height: MeltSpace.sm),
                                      MeltText(
                                        'You and ${widget.other.name} like each other.',
                                        variant: MeltTextVariant.bodyLarge,
                                        color: colors.textSecondary,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: MeltSpace.xl),
                                      const SectionLabel('Say something'),
                                      const SizedBox(height: MeltSpace.s10),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        spacing: MeltSpace.sm,
                                        runSpacing: MeltSpace.sm,
                                        children: [
                                          for (final o in openers)
                                            _OpenerChip(
                                              text: o,
                                              onTap: () => _close(
                                                MatchResult(
                                                  MatchChoice.message,
                                                  opener: o,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: MeltSpace.xl2),
                                      MeltButton(
                                        label: 'Send a message',
                                        expand: true,
                                        size: MeltButtonSize.lg,
                                        onPressed: () => _close(
                                          const MatchResult(
                                            MatchChoice.message,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: MeltSpace.md),
                                      MeltButton(
                                        label: 'Keep exploring',
                                        variant: MeltButtonVariant.ghost,
                                        expand: true,
                                        size: MeltButtonSize.lg,
                                        onPressed: () => _close(
                                          const MatchResult(
                                            MatchChoice.keepExploring,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
}

/// The two avatars sliding together inside a Wine scalloped bloom, with a heart between them.
class _Bloom extends StatelessWidget {
  const _Bloom({
    required this.me,
    required this.other,
    required this.slide,
    required this.pop,
  });

  final Profile me;
  final Profile other;
  final Animation<double> slide;
  final Animation<double> pop;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const avatar = 104.0;
    return Semantics(
      label: 'You and ${other.name}',
      image: true,
      child: SizedBox(
        width: 260,
        height: 220,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ScaleTransition(
              scale: pop,
              child: Container(
                width: 240,
                height: 210,
                decoration: ShapeDecoration(
                  color: colors.wine,
                  shape: const MeltShapeBorder(MeltShape.scallopedBloom),
                ),
              ),
            ),
            for (final (profile, side) in [(me, -1.0), (other, 1.0)])
              AnimatedBuilder(
                animation: slide,
                builder: (context, child) => Transform.translate(
                  offset: Offset(side * (46 + 60 * (1 - slide.value)), 0),
                  child: Transform.rotate(
                    angle: side * 0.08 * slide.value,
                    child: Opacity(
                      opacity: slide.value.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                ),
                child: ExcludeSemantics(
                  child: ProfileAvatar(
                    profile: profile,
                    size: avatar,
                    ring: true,
                  ),
                ),
              ),
            ScaleTransition(
              scale: pop,
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: colors.cream,
                  shape: const MeltShapeBorder(MeltShape.softBlob),
                ),
                child: MeltIcon(
                  MeltIcons.heart,
                  size: MeltIconSize.lg,
                  color: colors.wine,
                  strokeWidth: 2.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A suggested first line. Tapping it opens the chat with the line in the composer.
class _OpenerChip extends StatelessWidget {
  const _OpenerChip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MeltPressable(
      semanticLabel: 'Use opener: $text',
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: MeltSize.iconButton),
        padding: const EdgeInsets.symmetric(
          horizontal: MeltSpace.lg,
          vertical: MeltSpace.sm,
        ),
        decoration: ShapeDecoration(
          color: colors.lilac,
          shape: const MeltShapeBorder(MeltShape.organicPill),
        ),
        child: MeltText(
          text,
          variant: MeltTextVariant.bodyMedium,
          color: colors.onLightAccent,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

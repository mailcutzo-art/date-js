import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/message.dart';
import '../../shared/widgets/main_nav_bar.dart';
import '../../shared/widgets/message_bubble.dart';
import '../../shared/widgets/typing_indicator.dart';

/// Internal design-system reference ("lightweight Storybook"): every token, shape and component
/// in both themes. Reachable only where `kShowcaseEnabled` is true (debug builds, or a build with
/// `--dart-define=MELT_SHOWCASE=true`).
class MeltShowcase extends StatefulWidget {
  const MeltShowcase({super.key});

  @override
  State<MeltShowcase> createState() => _MeltShowcaseState();
}

class _MeltShowcaseState extends State<MeltShowcase> {
  bool _dark = true;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _dark ? MeltThemeData.dark : MeltThemeData.light,
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.colors.background,
          body: SafeArea(
            child: Column(
              children: [
                SubpageHeader(
                  title: 'Melt design system',
                  onBack: Navigator.of(context).maybePop,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    MeltSpace.screen,
                    0,
                    MeltSpace.screen,
                    MeltSpace.md,
                  ),
                  child: MeltSegmentedTabs<bool>(
                    options: const [
                      MeltTabOption(value: true, label: 'Dark'),
                      MeltTabOption(value: false, label: 'Light'),
                    ],
                    selected: _dark,
                    onChanged: (v) => setState(() => _dark = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      MeltSpace.screen,
                      0,
                      MeltSpace.screen,
                      MeltSpace.xl5,
                    ),
                    itemCount: showcaseSections.length,
                    itemBuilder: (context, i) =>
                        ShowcaseSection(section: showcaseSections[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One titled block of the showcase.
class ShowcaseSectionData {
  const ShowcaseSectionData(this.title, this.builder);

  final String title;
  final WidgetBuilder builder;
}

class ShowcaseSection extends StatelessWidget {
  const ShowcaseSection({required this.section, super.key});

  final ShowcaseSectionData section;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: MeltSpace.xl3),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MeltText(section.title, variant: MeltTextVariant.headlineMedium),
        const SizedBox(height: MeltSpace.lg),
        section.builder(context),
      ],
    ),
  );
}

/// Every section, in page order. Golden tests render these in groups.
final List<ShowcaseSectionData> showcaseSections = [
  ShowcaseSectionData('Colour', (_) => const _Colours()),
  ShowcaseSectionData('Typography', (_) => const _Typography()),
  ShowcaseSectionData('Melt shapes', (_) => const _Shapes()),
  ShowcaseSectionData('Motion', (_) => const _MorphDemo()),
  ShowcaseSectionData('Buttons', (_) => const _Buttons()),
  ShowcaseSectionData('Icon buttons', (_) => const _IconButtons()),
  ShowcaseSectionData('Inputs', (_) => const _Inputs()),
  ShowcaseSectionData('Chips and badges', (_) => const _Chips()),
  ShowcaseSectionData('Cards', (_) => const _Cards()),
  ShowcaseSectionData('Avatars and icons', (_) => const _AvatarsAndIcons()),
  ShowcaseSectionData('Navigation', (_) => const _Navigation()),
  ShowcaseSectionData('Chat', (_) => const _Chat()),
  ShowcaseSectionData('Feedback and overlays', (_) => const _Feedback()),
];

// ── Colour ───────────────────────────────────────────────────────────────────────────────────

class _Colours extends StatelessWidget {
  const _Colours();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // (name, fill, foreground drawn on it)
    final swatches = <(String, Color, Color)>[
      ('primary', c.primary, c.onPrimaryAction),
      ('primaryDeep', c.primaryDeep, c.onPrimaryAction),
      ('primarySoft', c.primarySoft, c.onPrimaryAction),
      ('wine', c.wine, c.onWine),
      ('denim', c.denim, c.onDenim),
      ('lilac', c.lilac, c.onLightAccent),
      ('cream', c.cream, c.onLightAccent),
      ('background', c.background, c.textPrimary),
      ('surface', c.surface, c.textPrimary),
      ('surfaceElevated', c.surfaceElevated, c.textPrimary),
      ('border', c.border, c.textPrimary),
      ('success', c.success, c.onSuccess),
      ('warning', c.warning, c.onWarning),
      ('error', c.error, c.textPrimary),
    ];
    final texts = <(String, Color)>[
      ('textPrimary', c.textPrimary),
      ('textSecondary', c.textSecondary),
      ('textMuted', c.textMuted),
      ('primaryText', c.primaryText),
      ('wineText', c.wineText),
      ('denimText', c.denimText),
      ('successText', c.successText),
      ('warningText', c.warningText),
      ('errorText', c.errorText),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            for (final (name, fill, fg) in swatches)
              Container(
                width: 116,
                height: 64,
                padding: const EdgeInsets.all(MeltSpace.sm),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: MeltRadius.mdAll,
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: MeltTypography.of(MeltTextVariant.badge)
                          .copyWith(color: fg),
                    ),
                    Text(
                      '${contrastBetween(fg, fill).toStringAsFixed(1)}:1',
                      style: MeltTypography.of(MeltTextVariant.badgeSmall)
                          .copyWith(color: fg),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        for (final (name, colour) in texts)
          Padding(
            padding: const EdgeInsets.only(bottom: MeltSpace.xs),
            child: Text(
              '$name  ${contrastBetween(colour, c.background).toStringAsFixed(1)}:1 on '
              'background, ${contrastBetween(colour, c.surface).toStringAsFixed(1)}:1 on surface',
              style: MeltTypography.of(MeltTextVariant.bodyMedium)
                  .copyWith(color: colour),
            ),
          ),
      ],
    );
  }
}

// ── Typography ───────────────────────────────────────────────────────────────────────────────

class _Typography extends StatelessWidget {
  const _Typography();

  @override
  Widget build(BuildContext context) {
    const rows = <(MeltTextVariant, String)>[
      (MeltTextVariant.displayLarge, 'Display L 40'),
      (MeltTextVariant.displayMedium, 'Display M 32'),
      (MeltTextVariant.headlineLarge, 'Headline L 28'),
      (MeltTextVariant.headlineMedium, 'Headline M 24'),
      (MeltTextVariant.titleLarge, 'Title L 20'),
      (MeltTextVariant.titleMedium, 'Title M 18'),
      (MeltTextVariant.bodyLarge, 'Body L 16: say something real.'),
      (MeltTextVariant.bodyMedium, 'Body M 14: say something real.'),
      (MeltTextVariant.bodySmall, 'Body S 12: say something real.'),
      (MeltTextVariant.button, 'Button 16'),
      (MeltTextVariant.caption, 'CAPTION 12'),
      (MeltTextVariant.romantic, 'Somewhere, a hello.'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (variant, sample) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: MeltSpace.sm),
            child: MeltText(sample, variant: variant),
          ),
      ],
    );
  }
}

// ── Shapes ───────────────────────────────────────────────────────────────────────────────────

String _shapeName(MeltShape s) => switch (s) {
  MeltShape.meltedCapsule => 'Melted capsule',
  MeltShape.organicPebble => 'Organic pebble',
  MeltShape.softBlob => 'Soft blob',
  MeltShape.scallopedBloom => 'Scalloped bloom',
  MeltShape.abstractSpark => 'Abstract spark',
  MeltShape.wavyRectangle => 'Wavy rectangle',
  MeltShape.asymmetricSquircle => 'Asymmetric squircle',
  MeltShape.organicPill => 'Organic pill',
};

class _Shapes extends StatelessWidget {
  const _Shapes();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Size sizeOf(MeltShape s) => switch (s) {
      MeltShape.meltedCapsule => const Size(156, 56),
      MeltShape.organicPill => const Size(110, 36),
      MeltShape.wavyRectangle => const Size(156, 96),
      _ => const Size(84, 84),
    };
    Color fillOf(MeltShape s) => switch (s) {
      MeltShape.softBlob => c.wine,
      MeltShape.abstractSpark => c.denim,
      MeltShape.scallopedBloom => c.lilac,
      MeltShape.organicPill => c.surfaceElevated,
      _ => c.primary,
    };
    return Wrap(
      spacing: MeltSpace.lg,
      runSpacing: MeltSpace.lg,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (final shape in MeltShape.values)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: sizeOf(shape).width,
                height: sizeOf(shape).height,
                decoration: ShapeDecoration(
                  color: fillOf(shape),
                  shape: MeltShapeBorder(shape),
                ),
              ),
              const SizedBox(height: MeltSpace.xs),
              MeltText(_shapeName(shape), variant: MeltTextVariant.caption),
            ],
          ),
      ],
    );
  }
}

/// Tap to morph through all eight shapes (instant under reduced motion).
class _MorphDemo extends StatefulWidget {
  const _MorphDemo();

  @override
  State<_MorphDemo> createState() => _MorphDemoState();
}

class _MorphDemoState extends State<_MorphDemo> {
  int _index = 1;
  bool _liked = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = MeltShape.values[_index % MeltShape.values.length];
    return Row(
      children: [
        MeltPressable(
          semanticLabel: 'Morph to the next shape',
          onTap: () => setState(() => _index++),
          child: AnimatedContainer(
            duration: MeltMotion.of(context, MeltMotion.morph),
            curve: MeltMotion.melt,
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: c.primary,
              shape: MeltShapeBorder(shape),
            ),
            child: MeltText(
              'tap',
              variant: MeltTextVariant.button,
              color: c.onPrimaryAction,
            ),
          ),
        ),
        const SizedBox(width: MeltSpace.xl2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MeltText(_shapeName(shape), variant: MeltTextVariant.titleMedium),
              const SizedBox(height: MeltSpace.sm),
              MeltButton(
                label: _liked ? 'Liked' : 'Like',
                leadingIcon: MeltIcons.heart,
                variant: _liked
                    ? MeltButtonVariant.wine
                    : MeltButtonVariant.outline,
                shape: _liked ? MeltShape.softBlob : MeltShape.meltedCapsule,
                onPressed: () => setState(() => _liked = !_liked),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Buttons ──────────────────────────────────────────────────────────────────────────────────

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    void noop() {}
    const variants = <(MeltButtonVariant, String)>[
      (MeltButtonVariant.primary, 'Primary'),
      (MeltButtonVariant.soft, 'Secondary'),
      (MeltButtonVariant.outline, 'Outlined'),
      (MeltButtonVariant.wine, 'Wine'),
      (MeltButtonVariant.denim, 'Denim'),
      (MeltButtonVariant.ghost, 'Text only'),
      (MeltButtonVariant.destructive, 'Destructive'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            for (final (v, label) in variants)
              MeltButton(label: label, variant: v, onPressed: noop),
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        const MeltText('States', variant: MeltTextVariant.caption),
        const SizedBox(height: MeltSpace.sm),
        Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            const MeltButton(label: 'Disabled'),
            MeltButton(label: 'Loading', loading: true, onPressed: noop),
            MeltButton(
              label: 'Compact',
              size: MeltButtonSize.sm,
              variant: MeltButtonVariant.soft,
              onPressed: noop,
            ),
            MeltButton(
              label: 'Next',
              trailingIcon: MeltIcons.arrowRight,
              variant: MeltButtonVariant.denim,
              onPressed: noop,
            ),
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        MeltButton(
          label: 'Continue',
          size: MeltButtonSize.lg,
          expand: true,
          onPressed: noop,
        ),
        const SizedBox(height: MeltSpace.sm),
        MeltButton(
          label: 'Continue with Google',
          leadingIcon: MeltIcons.user,
          size: MeltButtonSize.lg,
          variant: MeltButtonVariant.outline,
          shape: MeltShape.organicPill,
          expand: true,
          onPressed: noop,
        ),
      ],
    );
  }
}

class _IconButtons extends StatelessWidget {
  const _IconButtons();

  @override
  Widget build(BuildContext context) {
    void noop() {}
    return Wrap(
      spacing: MeltSpace.lg,
      runSpacing: MeltSpace.lg,
      children: [
        MeltIconButton(
          icon: MeltIcons.close,
          semanticLabel: 'Skip',
          variant: MeltButtonVariant.soft,
          size: MeltSize.iconButtonLarge,
          iconSize: MeltSize.icon,
          onPressed: noop,
        ),
        MeltIconButton(
          icon: MeltIcons.spark,
          semanticLabel: 'Spark',
          variant: MeltButtonVariant.denim,
          shape: MeltShape.abstractSpark,
          size: MeltSize.iconButtonLarge,
          iconSize: MeltSize.icon,
          onPressed: noop,
        ),
        MeltIconButton(
          icon: MeltIcons.heart,
          semanticLabel: 'Like',
          variant: MeltButtonVariant.wine,
          shape: MeltShape.softBlob,
          size: MeltSize.iconButtonLarge,
          iconSize: MeltSize.iconLarge,
          onPressed: noop,
        ),
        MeltIconButton(
          icon: MeltIcons.crown,
          semanticLabel: 'Premium',
          variant: MeltButtonVariant.primary,
          shape: MeltShape.scallopedBloom,
          size: MeltSize.iconButtonLarge,
          iconSize: MeltSize.icon,
          onPressed: noop,
        ),
        MeltIconButton(
          icon: MeltIcons.settings,
          semanticLabel: 'Settings',
          variant: MeltButtonVariant.soft,
          shape: MeltShape.asymmetricSquircle,
          iconSize: MeltSize.iconSmall,
          onPressed: noop,
        ),
        MeltIconButton(
          icon: MeltIcons.back,
          semanticLabel: 'Back',
          variant: MeltButtonVariant.outline,
          iconSize: MeltSize.iconSmall,
          onPressed: noop,
        ),
      ],
    );
  }
}

// ── Inputs ───────────────────────────────────────────────────────────────────────────────────

class _Inputs extends StatefulWidget {
  const _Inputs();

  @override
  State<_Inputs> createState() => _InputsState();
}

class _InputsState extends State<_Inputs> {
  bool _on = true;
  final _filled = TextEditingController(text: 'Aria');

  @override
  void dispose() {
    _filled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MeltSpace.md,
      children: [
        const MeltTextField(hint: 'Your first name'),
        MeltTextField(controller: _filled, helperText: 'Shown on your profile'),
        const MeltTextField(
          hint: 'Phone number',
          errorText: 'Enter a 10-digit number',
        ),
        const MeltTextField(hint: 'Disabled', enabled: false),
        const MeltTextField(
          hint: 'Search people',
          leading: MeltIcon(MeltIcons.search),
        ),
        Row(
          children: [
            const Expanded(
              child: MeltText(
                'Show my distance',
                variant: MeltTextVariant.bodyLarge,
              ),
            ),
            MeltSwitch(
              value: _on,
              semanticLabel: 'Show my distance',
              onChanged: (v) => setState(() => _on = v),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Chips ────────────────────────────────────────────────────────────────────────────────────

class _Chips extends StatefulWidget {
  const _Chips();

  @override
  State<_Chips> createState() => _ChipsState();
}

class _ChipsState extends State<_Chips> {
  final _selected = <String>{'Hiking', 'Coffee'};

  @override
  Widget build(BuildContext context) {
    const interests = ['Hiking', 'Coffee', 'Photography', 'Dogs', 'Art'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            for (final i in interests)
              MeltChip(
                label: i,
                selected: _selected.contains(i),
                onTap: () => setState(
                  () => _selected.contains(i)
                      ? _selected.remove(i)
                      : _selected.add(i),
                ),
              ),
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        const Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            MeltBadge(text: 'NEW'),
            MeltBadge(text: 'Verified', variant: MeltBadgeVariant.success),
            MeltBadge(text: 'Save 33%', variant: MeltBadgeVariant.amber),
            MeltBadge(text: 'Blocked', variant: MeltBadgeVariant.destructive),
            MeltBadge(text: 'Muted', variant: MeltBadgeVariant.muted),
            MeltBadge(text: 'Outline', variant: MeltBadgeVariant.outline),
          ],
        ),
      ],
    );
  }
}

// ── Cards ────────────────────────────────────────────────────────────────────────────────────

class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MeltSpace.lg,
      children: [
        const MeltCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              MeltCardHeader(
                children: [
                  MeltCardTitle('Standard card'),
                  MeltCardDescription(
                    'Settings, lists and forms keep simple geometry.',
                  ),
                ],
              ),
              MeltCardContent(child: SizedBox(height: MeltSpace.sm)),
            ],
          ),
        ),
        MeltCard(
          shape: MeltShape.wavyRectangle,
          color: c.primary,
          bordered: false,
          padding: const EdgeInsets.all(MeltSpace.xl2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MeltText(
                'Go Premium',
                variant: MeltTextVariant.headlineMedium,
                color: c.onPrimaryAction,
              ),
              const SizedBox(height: MeltSpace.xs),
              MeltText(
                'See who likes you and browse privately.',
                variant: MeltTextVariant.bodyMedium,
                color: c.onPrimaryAction,
              ),
            ],
          ),
        ),
        MeltCard(
          shape: MeltShape.wavyRectangle,
          color: c.surfaceElevated,
          bordered: false,
          padding: const EdgeInsets.all(MeltSpace.xl2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MeltText(
                'MY PERFECT SUNDAY',
                variant: MeltTextVariant.caption,
                color: c.wineText,
              ),
              const SizedBox(height: MeltSpace.sm),
              const MeltText(
                'Market at nine, a long walk, and someone to argue about dessert with.',
                variant: MeltTextVariant.bio,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Avatars and icons ────────────────────────────────────────────────────────────────────────

class _AvatarsAndIcons extends StatelessWidget {
  const _AvatarsAndIcons();

  @override
  Widget build(BuildContext context) {
    const icons = [
      MeltIcons.heart,
      MeltIcons.spark,
      MeltIcons.discover,
      MeltIcons.chats,
      MeltIcons.cards,
      MeltIcons.user,
      MeltIcons.crown,
      MeltIcons.gem,
      MeltIcons.lock,
      MeltIcons.blocked,
      MeltIcons.camera,
      MeltIcons.send,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          spacing: MeltSpace.md,
          children: [
            MeltAvatar(name: 'Aria', size: 56),
            MeltAvatar(name: 'Tara Nair', size: 48),
            MeltAvatar(name: 'Vikram', size: 40),
            MeltAvatar(name: 'Sam', size: 32),
          ],
        ),
        const SizedBox(height: MeltSpace.lg),
        Wrap(
          spacing: MeltSpace.lg,
          runSpacing: MeltSpace.md,
          children: [for (final i in icons) MeltIcon(i, size: MeltSize.icon)],
        ),
      ],
    );
  }
}

// ── Navigation ───────────────────────────────────────────────────────────────────────────────

class _Navigation extends StatefulWidget {
  const _Navigation();

  @override
  State<_Navigation> createState() => _NavigationState();
}

class _NavigationState extends State<_Navigation> {
  int _index = 0;
  String _tab = 'Matches';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MeltSegmentedTabs<String>(
          options: const [
            MeltTabOption(value: 'Matches', label: 'Matches'),
            MeltTabOption(value: 'Likes', label: 'Likes you (3)'),
          ],
          selected: _tab,
          onChanged: (v) => setState(() => _tab = v),
        ),
        const SizedBox(height: MeltSpace.lg),
        ClipRRect(
          borderRadius: MeltRadius.lgAll,
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: MainNavBar(
              items: const [
                NavItem(icon: MeltIcons.discover, label: 'Discover'),
                NavItem(icon: MeltIcons.cards, label: 'Matches'),
                NavItem(icon: MeltIcons.chats, label: 'Chats', badge: 2),
                NavItem(icon: MeltIcons.user, label: 'Profile'),
              ],
              currentIndex: _index,
              onTap: (i) => setState(() => _index = i),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Chat ─────────────────────────────────────────────────────────────────────────────────────

class _Chat extends StatelessWidget {
  const _Chat();

  @override
  Widget build(BuildContext context) {
    final at = DateTime(2026, 12, 7, 10, 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MeltSpace.sm,
      children: [
        MessageBubble(
          message: Message(
            id: '1',
            fromMe: true,
            kind: MessageKind.text,
            sentAt: at,
            text: 'Your hiking photo is unfair. Where was that?',
            status: MessageStatus.read,
          ),
          showTime: true,
        ),
        MessageBubble(
          message: Message(
            id: '2',
            fromMe: false,
            kind: MessageKind.text,
            sentAt: at,
            text: 'Nandi Hills at sunrise. You should come next time.',
          ),
        ),
        const Align(alignment: Alignment.centerLeft, child: TypingIndicator()),
      ],
    );
  }
}

// ── Feedback and overlays ────────────────────────────────────────────────────────────────────

class _Feedback extends StatelessWidget {
  const _Feedback();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MeltSpace.lg,
      children: [
        const Row(
          spacing: MeltSpace.lg,
          children: [
            MeltSpinner(size: 24),
            Expanded(child: MeltProgressBar(progress: 0.6)),
          ],
        ),
        const Row(
          spacing: MeltSpace.md,
          children: [
            Skeleton(width: 48, height: 48, radius: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: MeltSpace.sm,
                children: [
                  Skeleton(width: 160, height: 14),
                  Skeleton(width: 220, height: 12),
                ],
              ),
            ),
          ],
        ),
        const EmptyState(
          title: 'No matches yet',
          body: 'Keep exploring: your people are out there.',
          icon: MeltIcons.heart,
          compact: true,
        ),
        Wrap(
          spacing: MeltSpace.sm,
          runSpacing: MeltSpace.sm,
          children: [
            MeltButton(
              label: 'Dialog',
              variant: MeltButtonVariant.soft,
              size: MeltButtonSize.sm,
              onPressed: () => showMeltDialog<void>(
                context,
                builder: (context) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DialogHeader(
                      children: [
                        DialogTitle("It's a match"),
                        DialogDescription('You and Aria liked each other.'),
                      ],
                    ),
                    DialogFooter(
                      children: [
                        MeltButton(
                          label: 'Say hello',
                          variant: MeltButtonVariant.wine,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            MeltButton(
              label: 'Bottom sheet',
              variant: MeltButtonVariant.soft,
              size: MeltButtonSize.sm,
              onPressed: () => showConfirmSheet(
                context,
                title: 'Block Aria?',
                description:
                    'They will not be able to see your profile or message you.',
                cancelLabel: 'Cancel',
                confirmLabel: 'Block',
              ),
            ),
            MeltButton(
              label: 'Toast',
              variant: MeltButtonVariant.soft,
              size: MeltButtonSize.sm,
              onPressed: () => ToastScope.of(context).success('Profile saved'),
            ),
          ],
        ),
      ],
    );
  }
}

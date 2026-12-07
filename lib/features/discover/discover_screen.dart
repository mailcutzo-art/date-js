import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/discover_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../app/router/app_routes.dart';
import '../../app/shell/root_shell.dart';
import '../../core/config/app_info.dart';
import '../../design_system/design_system.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/swipe.dart';
import '../../shared/widgets/match_overlay.dart';
import '../chat/safety_actions.dart';
import '../premium/premium_prompt.dart';
import 'feed_card.dart';
import 'filters_sheet.dart';
import '../../shared/brand/melt_drips.dart';

/// Share of the viewport one feed card takes; the next card peeks in below it.
const double kFeedCardFraction = 0.88;

/// How many cards carry the "More ›" hint until it is used.
const int kHintCards = 2;

/// Discover tab: a vertical feed of full-width profile cards. Like is on every card; ignoring
/// someone is just scrolling past (nothing is sent, and they may come back later, ranked lower).
/// "Not for me", Report and Block live in each card's ⋯ menu. Swipe a card sideways for details.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _scroll = ScrollController();

  /// Height of one card in the feed (set on layout).
  double _extent = 0;

  /// Cards above this index were scrolled past.
  int _passed = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Records the people scrolled past (locally only) and retires the details hint.
  void _onScroll() {
    if (_extent <= 0 || !_scroll.hasClients) return;
    final passed = (_scroll.offset / _extent).floor();
    if (passed <= _passed) return;
    final state = ref.read(discoverProvider);
    final notifier = ref.read(discoverProvider.notifier);
    for (var i = _passed; i < passed && i < state.deck.length; i++) {
      final id = state.deck[i].id;
      if (!state.liked.contains(id)) notifier.markSeen(id);
    }
    _passed = passed;
    if (passed >= kHintCards) {
      ref.read(feedHintSeenProvider.notifier).markSeen();
    }
  }

  /// Moves the feed on to the card after [index], once the like has had its moment.
  Future<void> _advanceFrom(int index) async {
    final wait = MeltMotion.of(context, MeltMotion.celebration);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (!mounted || !_scroll.hasClients) return;
    final target = math.min(
      (index + 1) * _extent,
      _scroll.position.maxScrollExtent,
    );
    if (target <= _scroll.offset) return;
    final duration = MeltMotion.of(context, MeltMotion.pageTransition * 2);
    if (duration == Duration.zero) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(
        target,
        duration: duration,
        curve: MeltMotion.smooth,
      );
    }
  }

  void _like(int index, Profile profile) {
    unawaited(
      ref.read(discoverProvider.notifier).swipe(profile, SwipeAction.like),
    );
    unawaited(_advanceFrom(index));
  }

  Future<void> _superLike(int index, Profile profile) async {
    final state = ref.read(discoverProvider);
    final notifier = ref.read(discoverProvider.notifier);
    if (state.superLikesUsed >= notifier.superLikeLimit) {
      await _outOfSuperLikes();
      return;
    }
    MeltHapticsScope.of(context).play(MeltHaptic.success);
    unawaited(notifier.swipe(profile, SwipeAction.superLike));
    unawaited(_advanceFrom(index));
  }

  Future<void> _outOfSuperLikes() => showPremiumPrompt(
    context,
    title: 'Out of Super Likes',
    body:
        'Free accounts get $kFreeSuperLikes Super Like a day. '
        'Premium gives you $kPremiumSuperLikes.',
  );

  /// The ⋯ menu: Not for me (a real pass: they never come back), Report and Block.
  Future<void> _menu(Profile profile) async {
    final choice = await showMeltBottomSheet<String>(
      context,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(children: [SheetTitle(profile.name)]),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Not for me',
            variant: MeltButtonVariant.secondary,
            leadingIcon: MeltIcons.eyeOff,
            onPressed: () => Navigator.of(sheet).pop('pass'),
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
    switch (choice) {
      case 'pass':
        await ref
            .read(discoverProvider.notifier)
            .swipe(profile, SwipeAction.pass);
        if (!mounted) return;
        final gone = !ref
            .read(discoverProvider)
            .deck
            .any((p) => p.id == profile.id);
        if (gone) {
          ref
              .read(toastControllerProvider)
              .show(
                'Got it',
                description: 'You won\'t see ${profile.name} again.',
              );
        }
      case 'report':
        await SafetyActions.report(context, ref, profile);
      case 'block':
        await SafetyActions.block(context, ref, profile);
    }
  }

  Future<void> _showMatch(Conversation match) async {
    final me = ref.read(sessionProvider).me;
    final notifier = ref.read(discoverProvider.notifier);
    if (me == null) {
      notifier.clearMatch();
      return;
    }
    final result = await showMatchOverlay(context, me: me, other: match.other);
    notifier.clearMatch();
    if (result.choice == MatchChoice.message && mounted) {
      await context.push(
        AppRoutes.chat(match.id, focus: true, draft: result.opener),
      );
    }
  }

  Future<void> _openFilters() async {
    final session = ref.read(sessionProvider);
    final next = await showFiltersSheet(
      context,
      current: ref.read(preferencesProvider),
      verifiedUnlocked: session.premium || (session.me?.verified ?? false),
      onLockedTap: () => showPremiumPrompt(
        context,
        title: 'Verified-only needs a badge',
        body:
            'Verify your selfie, or get Premium, to see only verified people.',
      ),
    );
    if (next != null) {
      ref.read(sessionProvider.notifier).updatePreferences(next);
    }
  }

  /// "Widen filters" on the empty feed: everyone, wider ages, twice the distance.
  void _widenFilters() {
    final p = ref.read(preferencesProvider);
    ref
        .read(sessionProvider.notifier)
        .updatePreferences(
          p.copyWith(
            minAge: math.max(kMinAgePref, p.minAge - 5),
            maxAge: math.min(kMaxAgePref, p.maxAge + 5),
            maxDistanceKm: math.min(kMaxDistanceKm, p.maxDistanceKm * 2),
            lookingFor: const {},
            verifiedOnly: false,
          ),
        );
    ref.read(toastControllerProvider).show('Filters widened');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(discoverProvider.select((s) => s.newMatch), (_, next) {
      if (next != null) _showMatch(next);
    });
    ref.listen(discoverProvider.select((s) => s.notice), (_, next) async {
      if (next == DiscoverNotice.none) return;
      ref.read(discoverProvider.notifier).clearNotice();
      if (next == DiscoverNotice.swipeFailed) {
        return showOfflineToast(
          ref,
          ref.read(discoverProvider.notifier).lastError,
        );
      }
      await _outOfSuperLikes();
    });
    // A reload (pull to refresh, new filters) starts the feed over.
    ref.listen(discoverProvider.select((s) => s.loading), (was, now) {
      if (was == true && now == false) _passed = 0;
    });

    final state = ref.watch(discoverProvider);
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MeltedHeader(
              seed: 0,
              child: _Header(state: state, onFilters: _openFilters),
            ),
            if (state.offline)
              const OfflineBanner(
                message: 'You\'re offline. Likes will fail until you\'re back.',
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _extent = constraints.maxHeight * kFeedCardFraction;
                  return _body(state);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Centres feed content and caps its width on tablets.
  static Widget _column(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: MeltSpace.columnMax),
      child: child,
    ),
  );

  Widget _body(DiscoverState state) {
    final notifier = ref.read(discoverProvider.notifier);
    if (state.failed) {
      return InlineState(
        icon: MeltIcons.alert,
        title: 'Could not load people',
        body: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: notifier.load,
      );
    }
    if (state.loading && state.deck.isEmpty) {
      return Semantics(
        label: 'Loading people nearby',
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 2,
          itemExtent: _extent,
          itemBuilder: (context, _) => _column(
            const Padding(
              padding: EdgeInsets.fromLTRB(
                MeltSpace.md,
                0,
                MeltSpace.md,
                MeltSpace.md,
              ),
              child: Skeleton(radius: MeltRadius.xxl),
            ),
          ),
        ),
      );
    }
    if (state.deck.isEmpty) {
      return _EmptyFeed(
        onWiden: _widenFilters,
        onLater: notifier.load,
        loading: state.loading,
      );
    }
    final myInterests = {...?ref.watch(sessionProvider).me?.interests};
    final hintSeen = ref.watch(feedHintSeenProvider);
    return RefreshIndicator(
      color: context.colors.primaryText,
      backgroundColor: context.colors.surfaceElevated,
      onRefresh: notifier.load,
      child: CustomScrollView(
        key: const PageStorageKey('discover-feed'),
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFixedExtentList.builder(
            itemExtent: _extent,
            itemCount: state.deck.length,
            itemBuilder: (context, i) {
              final profile = state.deck[i];
              return _column(
                FeedCard(
                  key: ValueKey(profile.id),
                  profile: profile,
                  liked: state.liked.contains(profile.id),
                  shared: {...profile.interests}.intersection(myInterests),
                  showHint: !hintSeen && i < kHintCards,
                  onLike: () => _like(i, profile),
                  onSuperLike: () => _superLike(i, profile),
                  onMenu: () => _menu(profile),
                  onOpenProfile: () =>
                      context.push(AppRoutes.profile(profile.id)),
                  onDetailsOpened: ref
                      .read(feedHintSeenProvider.notifier)
                      .markSeen,
                ),
              );
            },
          ),
          SliverToBoxAdapter(child: _column(_FeedEnd(onFilters: _openFilters))),
        ],
      ),
    );
  }
}

/// The fixed top bar: app name, super likes left and the filters button.
class _Header extends ConsumerWidget {
  const _Header({required this.state, required this.onFilters});

  final DiscoverState state;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limit = ref.read(discoverProvider.notifier).superLikeLimit;
    final left = math.max(0, limit - state.superLikesUsed);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeltSpace.xl,
        MeltSpace.sm,
        MeltSpace.md,
        MeltSpace.sm,
      ),
      child: Row(
        children: [
          const Flexible(
            child: MeltText(kAppName, variant: MeltTextVariant.h2, maxLines: 1),
          ),
          const Spacer(),
          if (state.deck.isNotEmpty) ...[
            _SuperLikesLeft(left: left, limit: limit),
            const SizedBox(width: MeltSpace.sm),
          ],
          CircleIconButton(
            icon: MeltIcons.settings,
            semanticLabel: 'Filters',
            tone: CircleButtonTone.soft,
            onPressed: onFilters,
          ),
        ],
      ),
    );
  }
}

/// "✦ 1 left": today's Super Likes, a Denim spark (discovery) on a soft pill.
class _SuperLikesLeft extends StatelessWidget {
  const _SuperLikesLeft({required this.left, required this.limit});

  final int left;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final out = left == 0;
    return Semantics(
      container: true,
      label: '$left of $limit super likes left today',
      child: ExcludeSemantics(
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: MeltSpace.md),
          decoration: ShapeDecoration(
            color: colors.surfaceElevated,
            shape: const MeltShapeBorder(MeltShape.organicPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MeltIcon(
                MeltIcons.spark,
                size: MeltIconSize.sm,
                color: out ? colors.textMuted : colors.denimText,
              ),
              const SizedBox(width: MeltSpace.xs),
              MeltText(
                out ? 'None left' : '$left left',
                variant: MeltTextVariant.buttonSmall,
                color: out ? colors.textSecondary : colors.foreground,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({
    required this.onWiden,
    required this.onLater,
    required this.loading,
  });

  final VoidCallback onWiden;
  final Future<void> Function() onLater;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MeltSpace.xl2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MeltSpace.columnMax),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: colors.denim,
                  shape: const MeltShapeBorder(MeltShape.abstractSpark),
                ),
                child: MeltIcon(
                  MeltIcons.search,
                  size: MeltIconSize.xl,
                  color: colors.onDenim,
                ),
              ),
              const SizedBox(height: MeltSpace.xl),
              const MeltText(
                'You\'ve seen everyone nearby',
                variant: MeltTextVariant.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MeltSpace.sm),
              const MeltText(
                'Widen your filters to meet more people, or check back later '
                'for new faces.',
                variant: MeltTextVariant.muted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: MeltSpace.xl),
              MeltButton(
                label: 'Widen filters',
                expand: true,
                onPressed: onWiden,
              ),
              const SizedBox(height: MeltSpace.sm),
              MeltButton(
                label: 'Check back later',
                variant: MeltButtonVariant.ghost,
                expand: true,
                loading: loading,
                onPressed: onLater,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Below the last card.
class _FeedEnd extends StatelessWidget {
  const _FeedEnd({required this.onFilters});

  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeltSpace.xl2,
        MeltSpace.xl,
        MeltSpace.xl2,
        MeltSpace.xl5,
      ),
      child: Column(
        children: [
          const MeltText(
            'That\'s everyone for now',
            variant: MeltTextVariant.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MeltSpace.xs),
          const MeltText(
            'Pull down to refresh. People you scrolled past may show up again.',
            variant: MeltTextVariant.muted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MeltSpace.lg),
          MeltButton(
            label: 'Change filters',
            variant: MeltButtonVariant.denim,
            onPressed: onFilters,
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_client.dart';
import '../../domain/models/conversation.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/swipe.dart';
import 'chat_providers.dart';
import 'repository_providers.dart';
import 'session_providers.dart';
import 'theme_providers.dart';

enum DiscoverNotice { none, superLikeLimit, swipeFailed }

/// Super likes a day: one for free accounts, five with Premium.
const int kFreeSuperLikes = 1;
const int kPremiumSuperLikes = 5;

class DiscoverState {
  const DiscoverState({
    this.deck = const [],
    this.loading = true,
    this.failed = false,
    this.offline = false,
    this.liked = const {},
    this.superLikesUsed = 0,
    this.newMatch,
    this.notice = DiscoverNotice.none,
  });

  /// The feed, best first. Liked people stay (shown as "Liked") until the next reload.
  final List<Profile> deck;
  final bool loading;

  /// The first load failed: nothing to show.
  final bool failed;

  /// The last network call failed while the feed was on screen (offline banner).
  final bool offline;

  /// Ids liked (or super liked) in this session of the feed.
  final Set<String> liked;
  final int superLikesUsed;

  /// Set when the last like produced a match; the UI shows the overlay then calls
  /// [DiscoverController.clearMatch].
  final Conversation? newMatch;
  final DiscoverNotice notice;

  DiscoverState copyWith({
    List<Profile>? deck,
    bool? loading,
    bool? failed,
    bool? offline,
    Set<String>? liked,
    int? superLikesUsed,
    Conversation? newMatch,
    bool clearMatch = false,
    DiscoverNotice? notice,
  }) {
    return DiscoverState(
      deck: deck ?? this.deck,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      offline: offline ?? this.offline,
      liked: liked ?? this.liked,
      superLikesUsed: superLikesUsed ?? this.superLikesUsed,
      newMatch: clearMatch ? null : (newMatch ?? this.newMatch),
      notice: notice ?? this.notice,
    );
  }
}

/// The Discover feed. Scrolling past someone records nothing on the server: they may come
/// back, ranked after the people not seen yet. Only "Not for me" sends a pass.
class DiscoverController extends Notifier<DiscoverState> {
  /// Scrolled past without a like, in this app session.
  final _seen = <String>{};

  @override
  DiscoverState build() {
    final signedIn = ref.watch(
      sessionProvider.select((s) => s.stage == AuthStage.signedIn),
    );
    if (!signedIn) return const DiscoverState(loading: false);
    ref.listen(preferencesProvider, (_, _) => unawaited(load()));
    unawaited(Future<void>.microtask(load));
    return const DiscoverState();
  }

  int get superLikeLimit =>
      ref.read(sessionProvider).premium ? kPremiumSuperLikes : kFreeSuperLikes;

  Future<void> load() async {
    state = state.copyWith(loading: true, failed: false);
    try {
      final fetched = await ref
          .read(discoveryRepositoryProvider)
          .fetchDeck(ref.read(preferencesProvider));
      if (!ref.mounted) return;
      // Not seen yet first; people scrolled past come back after them.
      final deck = [
        ...fetched.where((p) => !_seen.contains(p.id)),
        ...fetched.where((p) => _seen.contains(p.id)),
      ];
      state = state.copyWith(
        deck: deck,
        loading: false,
        offline: false,
        liked: const {},
      );
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        loading: false,
        failed: state.deck.isEmpty,
        offline: state.deck.isNotEmpty,
      );
    }
  }

  /// Why the last swipe failed (offline, or refused: `like_limit`, `rate_limited`).
  Object? lastError;

  /// The user scrolled past [profileId] (nothing is sent).
  void markSeen(String profileId) => _seen.add(profileId);

  /// Likes or super likes [profile]: it turns "Liked" at once and the match (if any) is
  /// surfaced through [DiscoverState.newMatch]. A refused super like or a failed request turns
  /// it back. [SwipeAction.pass] is "Not for me": the card leaves for good.
  Future<void> swipe(Profile profile, SwipeAction action) async {
    final pass = action == SwipeAction.pass;
    if (!pass && state.liked.contains(profile.id)) return;
    final before = state.deck;
    state = pass
        ? state.copyWith(
            deck: state.deck.where((p) => p.id != profile.id).toList(),
          )
        : state.copyWith(liked: {...state.liked, profile.id});
    final SwipeOutcome outcome;
    try {
      outcome = await ref
          .read(discoveryRepositoryProvider)
          .swipe(profile, action, premium: ref.read(sessionProvider).premium);
    } on Object catch (error) {
      if (ref.mounted) {
        lastError = error;
        state = state.copyWith(
          deck: pass ? before : null,
          liked: {...state.liked}..remove(profile.id),
          offline: error is! ApiException,
          notice: DiscoverNotice.swipeFailed,
        );
      }
      return;
    }
    if (!ref.mounted) return;
    if (outcome.limitReached) {
      state = state.copyWith(
        liked: {...state.liked}..remove(profile.id),
        superLikesUsed: superLikeLimit,
        notice: DiscoverNotice.superLikeLimit,
      );
      return;
    }
    state = state.copyWith(
      offline: false,
      superLikesUsed: action == SwipeAction.superLike
          ? state.superLikesUsed + 1
          : null,
    );
    final match = outcome.conversation;
    if (outcome.matched && match != null) {
      ref.read(conversationsProvider.notifier).addMatch(match);
      state = state.copyWith(newMatch: match);
    }
  }

  /// Drops [profileId] from the feed (blocked or reported people).
  void hide(String profileId) => state = state.copyWith(
    deck: state.deck.where((p) => p.id != profileId).toList(),
  );

  void clearMatch() => state = state.copyWith(clearMatch: true);

  void clearNotice() => state = state.copyWith(notice: DiscoverNotice.none);
}

final discoverProvider = NotifierProvider<DiscoverController, DiscoverState>(
  DiscoverController.new,
);

final likesYouProvider = FutureProvider<List<Profile>>((ref) {
  ref.watch(sessionProvider.select((s) => s.me?.id)); // refetch per user
  return ref.watch(discoveryRepositoryProvider).fetchLikesYou();
});

/// Whether the "More ›" hint (swipe a card sideways for details) was used up. It shows on the
/// first two cards until the user opens details once or scrolls past them; then never again.
class FeedHintController extends Notifier<bool> {
  static const String storageKey = 'melt.feedHintSeen';

  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider)?.getBool(storageKey) ?? false;

  void markSeen() {
    if (state) return;
    state = true;
    ref.read(sharedPreferencesProvider)?.setBool(storageKey, true);
  }
}

final feedHintSeenProvider = NotifierProvider<FeedHintController, bool>(
  FeedHintController.new,
);

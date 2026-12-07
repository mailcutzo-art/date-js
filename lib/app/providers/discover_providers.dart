import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/conversation.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/swipe.dart';
import 'chat_providers.dart';
import 'repository_providers.dart';
import 'session_providers.dart';

enum DiscoverNotice { none, superLikeLimit, swipeFailed }

class DiscoverState {
  const DiscoverState({
    this.deck = const [],
    this.loading = true,
    this.failed = false,
    this.newMatch,
    this.notice = DiscoverNotice.none,
  });

  final List<Profile> deck;
  final bool loading;
  final bool failed;

  /// Set when the last swipe produced a match; the UI shows the overlay then calls
  /// [DiscoverController.clearMatch].
  final Conversation? newMatch;
  final DiscoverNotice notice;

  DiscoverState copyWith({
    List<Profile>? deck,
    bool? loading,
    bool? failed,
    Conversation? newMatch,
    bool clearMatch = false,
    DiscoverNotice? notice,
  }) {
    return DiscoverState(
      deck: deck ?? this.deck,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      newMatch: clearMatch ? null : (newMatch ?? this.newMatch),
      notice: notice ?? this.notice,
    );
  }
}

class DiscoverController extends Notifier<DiscoverState> {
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

  Future<void> load() async {
    state = state.copyWith(loading: true, failed: false);
    try {
      final deck = await ref
          .read(discoveryRepositoryProvider)
          .fetchDeck(ref.read(preferencesProvider));
      if (!ref.mounted) return;
      state = state.copyWith(deck: deck, loading: false);
    } on Object {
      if (ref.mounted) state = state.copyWith(loading: false, failed: true);
    }
  }

  /// Removes [profile] from the deck and records the swipe. A match is surfaced through
  /// [DiscoverState.newMatch]; a refused super like (or a failed request) puts the card back.
  Future<void> swipe(Profile profile, SwipeAction action) async {
    state = state.copyWith(
      deck: state.deck.where((p) => p.id != profile.id).toList(),
    );
    final SwipeOutcome outcome;
    try {
      outcome = await ref
          .read(discoveryRepositoryProvider)
          .swipe(profile, action, premium: ref.read(sessionProvider).premium);
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          deck: [profile, ...state.deck],
          notice: DiscoverNotice.swipeFailed,
        );
      }
      return;
    }
    if (!ref.mounted) return;
    if (outcome.limitReached) {
      state = state.copyWith(
        deck: [profile, ...state.deck],
        notice: DiscoverNotice.superLikeLimit,
      );
      return;
    }
    final match = outcome.conversation;
    if (outcome.matched && match != null) {
      ref.read(conversationsProvider.notifier).addMatch(match);
      state = state.copyWith(newMatch: match);
    }
  }

  /// Drops [profileId] from the deck (blocked or reported people).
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

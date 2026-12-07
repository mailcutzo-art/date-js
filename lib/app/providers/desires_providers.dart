import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/desires.dart';
import '../../domain/models/message.dart';
import 'chat_providers.dart';
import 'repository_providers.dart';
import 'session_providers.dart';

/// The signed-in user's own desires. Loaded on sign-in, never shown to anyone but them unless
/// they choose to (see [DesireVisibility]).
class MyDesiresController extends AsyncNotifier<Desires> {
  @override
  Future<Desires> build() async {
    final signedIn = ref.watch(
      sessionProvider.select((s) => s.stage == AuthStage.signedIn),
    );
    if (!signedIn) return const Desires();
    return ref.read(desiresRepositoryProvider).fetchMine();
  }

  /// Saves [desires]; throws (and keeps the old value) when the save fails.
  Future<void> save(Desires desires) async {
    final saved = await ref.read(desiresRepositoryProvider).saveMine(desires);
    state = AsyncData(saved);
  }

  /// Deletes every desire and every grant made from chats.
  Future<void> deleteAll() async {
    await ref.read(desiresRepositoryProvider).deleteMine();
    state = const AsyncData(Desires());
  }

  /// Shares [groupIds] with the match of [conversationId]. Someone whose desires are
  /// "Only me" moves to "Matches I choose" first (the share sheet says so). The new system
  /// line lands in the chat.
  Future<void> shareWith(String conversationId, Set<String> groupIds) async {
    var mine = state.value ?? await future;
    if (mine.visibility == DesireVisibility.onlyMe && groupIds.isNotEmpty) {
      await save(mine = mine.copyWith(visibility: DesireVisibility.chosen));
    }
    final outcome = await ref
        .read(desiresRepositoryProvider)
        .share(conversationId, groupIds);
    final message = outcome.message;
    if (message != null) {
      ref
          .read(conversationsProvider.notifier)
          .addLocal(conversationId, message);
    }
    ref.invalidate(sharedDesiresProvider(conversationId));
  }
}

final myDesiresProvider = AsyncNotifierProvider<MyDesiresController, Desires>(
  MyDesiresController.new,
);

/// What the user and the match of a conversation see of each other's desires. Refetched when
/// either side shares (a new "shared some desires" line).
final sharedDesiresProvider = FutureProvider.family<SharedDesires, String>((
  ref,
  conversationId,
) {
  ref.watch(
    conversationProvider(conversationId).select(
      (c) =>
          c?.messages.where((m) => m.kind == MessageKind.desiresShared).length,
    ),
  );
  return ref.read(desiresRepositoryProvider).forConversation(conversationId);
});

/// "3 things in common" for a conversation, or null when not both sides have shared.
final desiresInCommonProvider = Provider.family<int?, String>((
  ref,
  conversationId,
) {
  final shared = ref.watch(sharedDesiresProvider(conversationId)).value;
  final mine = ref.watch(myDesiresProvider).value;
  if (shared == null || mine == null) return null;
  return shared.inCommon(mine);
});

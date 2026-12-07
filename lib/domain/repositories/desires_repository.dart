import '../models/desires.dart';
import '../models/message.dart';

/// The result of sharing desires from a chat: what each side now sees, and the system line the
/// sharer's chat shows ("You shared some desires with ...").
class ShareOutcome {
  const ShareOutcome({required this.desires, this.message});

  final SharedDesires desires;

  /// Null when the share only took groups away (nothing new to announce).
  final Message? message;
}

/// The user's desires and what they share with each match. Sensitive data: a real server keeps
/// it encrypted at rest and out of analytics (see `api/openapi.yaml`).
abstract interface class DesiresRepository {
  /// Empty [Desires] (only me) until the user adds some.
  Future<Desires> fetchMine();

  Future<Desires> saveMine(Desires desires);

  /// Deletes every desire and every grant to matches.
  Future<void> deleteMine();

  /// What the user and the match of [conversationId] can see of each other.
  Future<SharedDesires> forConversation(String conversationId);

  /// Shares the user's [groupIds] with the match of [conversationId] (replacing earlier
  /// grants; an empty set revokes them all).
  Future<ShareOutcome> share(String conversationId, Set<String> groupIds);
}

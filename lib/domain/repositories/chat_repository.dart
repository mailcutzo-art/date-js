import '../models/conversation.dart';
import '../models/message.dart';
import '../models/report_reason.dart';

/// Something that happened on the server while the app was listening.
sealed class ChatEvent {
  const ChatEvent();
}

class MessageReceived extends ChatEvent {
  const MessageReceived(this.conversationId, this.message);
  final String conversationId;
  final Message message;
}

class TypingChanged extends ChatEvent {
  const TypingChanged(this.conversationId, {required this.typing});
  final String conversationId;
  final bool typing;
}

/// The other person read everything the user sent in [conversationId].
class ConversationRead extends ChatEvent {
  const ConversationRead(this.conversationId);
  final String conversationId;
}

class MatchCreated extends ChatEvent {
  const MatchCreated(this.conversation);
  final Conversation conversation;
}

/// Unmatched or blocked (by either side).
class ConversationRemoved extends ChatEvent {
  const ConversationRemoved(this.conversationId);
  final String conversationId;
}

/// The live connection came back after a drop: events may have been missed, so reload.
class Reconnected extends ChatEvent {
  const Reconnected();
}

abstract interface class ChatRepository {
  Future<List<Conversation>> loadConversations();

  /// Live events for the signed-in user. Listen once; cancel to disconnect.
  Stream<ChatEvent> events();

  /// Stores [message] (its id is the client id) and returns the server's copy.
  Future<Message> send(String conversationId, Message message);

  Future<void> markRead(String conversationId);

  /// Tells the other person the user started or stopped typing (the realtime `typing` frame).
  /// Best effort: dropped while offline. Callers throttle it (see `TypingThrottle`).
  void sendTyping(String conversationId, {required bool typing});

  Future<void> report(String profileId, ReportReason reason);

  Future<void> block(String profileId);

  Future<void> unmatch(String conversationId);
}

import 'conversation.dart';

enum SwipeAction { pass, like, superLike }

class SwipeOutcome {
  const SwipeOutcome({
    required this.matched,
    this.limitReached = false,
    this.conversation,
  });

  final bool matched;

  /// True when a free account is out of super likes; nothing was recorded.
  final bool limitReached;

  /// The new conversation when [matched].
  final Conversation? conversation;
}

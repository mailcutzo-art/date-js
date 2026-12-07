import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/conversation.dart';
import '../../domain/models/message.dart';
import '../../domain/models/report_reason.dart';
import '../../data/api/api_client.dart';
import '../../domain/repositories/chat_repository.dart';
import 'repository_providers.dart';
import 'session_providers.dart';

class ConversationsState {
  const ConversationsState({this.items = const [], this.loading = true});

  /// Most recent activity first.
  final List<Conversation> items;
  final bool loading;

  int get unread => items.fold(0, (sum, c) => sum + c.unread);
}

/// The user's matches and messages. Loads once signed in, then follows the live event stream;
/// signing out (or in as someone else) starts it over.
class ConversationsController extends Notifier<ConversationsState> {
  String? _openId;
  int _nextId = 0;

  @override
  ConversationsState build() {
    final signedIn = ref.watch(
      sessionProvider.select((s) => s.stage == AuthStage.signedIn),
    );
    if (!signedIn) return const ConversationsState(loading: false);
    final events = ref.read(chatRepositoryProvider).events().listen(_onEvent);
    ref.onDispose(events.cancel);
    unawaited(Future<void>.microtask(load));
    return const ConversationsState();
  }

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  Future<void> load() async {
    try {
      final items = await _repo.loadConversations();
      if (!ref.mounted) return;
      state = ConversationsState(items: _sorted(items), loading: false);
    } on Object {
      // Offline: keep what is shown; the next reconnect reloads.
      if (ref.mounted) _set(state.items);
    }
  }

  void _onEvent(ChatEvent event) {
    switch (event) {
      case MessageReceived(:final conversationId, :final message):
        final c = byId(conversationId);
        if (c == null || c.messages.any((m) => m.id == message.id)) return;
        final open = _openId == conversationId;
        _replace(
          c.copyWith(
            messages: [...c.messages, message],
            typing: false,
            unread: open || message.fromMe ? c.unread : c.unread + 1,
          ),
        );
        if (open && !message.fromMe) unawaited(_markReadRemote(c.id));
      case TypingChanged(:final conversationId, :final typing):
        final c = byId(conversationId);
        if (c != null) _replace(c.copyWith(typing: typing));
      case ConversationRead(:final conversationId):
        final c = byId(conversationId);
        if (c == null) return;
        _replace(
          c.copyWith(
            messages: [
              for (final m in c.messages)
                m.fromMe && m.status == MessageStatus.sent
                    ? m.copyWith(status: MessageStatus.read)
                    : m,
            ],
          ),
        );
      case MatchCreated(:final conversation):
        if (byId(conversation.id) != null) return;
        addMatch(conversation);
        ref.read(lateMatchProvider.notifier).announce(conversation);
      case MessageOpened(
        :final conversationId,
        :final messageId,
        :final openedAt,
      ):
        _markOpened(conversationId, messageId, openedAt);
      case ConversationRemoved(:final conversationId):
        _remove(conversationId);
      case Reconnected():
        unawaited(load());
    }
  }

  List<Conversation> _sorted(List<Conversation> items) {
    final copy = [...items];
    DateTime activity(Conversation c) => c.last?.sentAt ?? c.matchedAt;
    copy.sort((a, b) => activity(b).compareTo(activity(a)));
    return copy;
  }

  void _set(List<Conversation> items) =>
      state = ConversationsState(items: _sorted(items), loading: false);

  void _replace(Conversation updated) =>
      _set([for (final c in state.items) c.id == updated.id ? updated : c]);

  Conversation? byId(String id) {
    for (final c in state.items) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The conversation with [profileId], if they are matched.
  Conversation? byProfile(String profileId) {
    for (final c in state.items) {
      if (c.other.id == profileId) return c;
    }
    return null;
  }

  /// Adds a message the server created for the user (the "you shared some desires" line).
  void addLocal(String id, Message message) {
    final c = byId(id);
    if (c == null || c.messages.any((m) => m.id == message.id)) return;
    _replace(c.copyWith(messages: [...c.messages, message]));
  }

  /// Sends the user's typing state to the other person (throttled by the chat screen).
  void sendTyping(String id, {required bool typing}) {
    try {
      _repo.sendTyping(id, typing: typing);
    } on Object {
      // Best effort.
    }
  }

  void addMatch(Conversation conversation) {
    if (byId(conversation.id) != null) return;
    _set([conversation, ...state.items]);
  }

  /// The chat screen tells the list which conversation is on screen, so replies that arrive
  /// meanwhile do not count as unread.
  void setOpen(String? id) {
    _openId = id;
    if (id != null) markRead(id);
  }

  void markRead(String id) {
    final c = byId(id);
    if (c == null || c.unread == 0) return;
    _replace(c.copyWith(unread: 0));
    unawaited(_markReadRemote(id));
  }

  Future<void> _markReadRemote(String id) =>
      _repo.markRead(id).then((_) {}, onError: (Object _) {});

  Future<void> sendText(String id, String text) => _send(
    id,
    Message(
      id: 'o-${_nextId++}',
      fromMe: true,
      kind: MessageKind.text,
      text: text.trim(),
      sentAt: DateTime.now(),
    ),
  );

  /// Photos are view once unless the user turned it off in the attach sheet.
  Future<void> sendImage(String id, int seed, {bool viewOnce = true}) => _send(
    id,
    Message(
      id: 'o-${_nextId++}',
      fromMe: true,
      kind: MessageKind.image,
      imageSeed: seed,
      viewOnce: viewOnce,
      sentAt: DateTime.now(),
    ),
  );

  Future<void> sendVideo(
    String id,
    int seed,
    int seconds, {
    bool viewOnce = true,
  }) => _send(
    id,
    Message(
      id: 'o-${_nextId++}',
      fromMe: true,
      kind: MessageKind.video,
      imageSeed: seed,
      videoSeconds: seconds,
      viewOnce: viewOnce,
      sentAt: DateTime.now(),
    ),
  );

  /// Opens a received view-once photo or video: the media comes back once and the message
  /// shows "Opened" from then on. Throws `already_opened` when it was opened elsewhere.
  Future<OpenedMedia> openMedia(String id, String messageId) async {
    try {
      final media = await _repo.openMedia(id, messageId);
      _markOpened(id, messageId, media.openedAt);
      return media;
    } on ApiException catch (e) {
      if (e.code == 'already_opened') {
        _markOpened(id, messageId, DateTime.now());
      }
      rethrow;
    }
  }

  void _markOpened(String id, String messageId, DateTime at) {
    final c = ref.mounted ? byId(id) : null;
    if (c == null) return;
    _replace(
      c.copyWith(
        messages: [
          for (final m in c.messages)
            m.id == messageId && !m.opened ? m.copyWith(openedAt: at) : m,
        ],
      ),
    );
  }

  Future<void> sendVoice(String id, int seconds) => _send(
    id,
    Message(
      id: 'o-${_nextId++}',
      fromMe: true,
      kind: MessageKind.voice,
      voiceSeconds: seconds,
      sentAt: DateTime.now(),
    ),
  );

  /// Shows [message] at once as sending, then swaps in the server's copy. On failure the
  /// message is taken back out and the error rethrown for the screen to report.
  Future<void> _send(String id, Message message) async {
    final conversation = byId(id);
    if (conversation == null) return;
    if (message.kind == MessageKind.text && message.text.isEmpty) return;
    final pending = message.copyWith(status: MessageStatus.sending);
    _replace(
      conversation.copyWith(messages: [...conversation.messages, pending]),
    );
    Message? stored;
    try {
      stored = await _repo.send(id, message);
    } finally {
      final current = ref.mounted ? byId(id) : null;
      if (current != null) {
        _replace(
          current.copyWith(
            messages: [
              for (final m in current.messages)
                if (m.id != message.id) m else ?stored,
            ],
          ),
        );
      }
    }
  }

  Future<void> report(String id, ReportReason reason) async {
    final c = byId(id);
    if (c == null) return;
    await _repo.report(c.other.id, reason);
  }

  Future<void> block(String id) async {
    final c = byId(id);
    if (c == null) return;
    await _repo.block(c.other.id);
    _remove(id);
  }

  Future<void> unmatch(String id) async {
    await _repo.unmatch(id);
    _remove(id);
  }

  void _remove(String id) => state = ConversationsState(
    items: [
      for (final c in state.items)
        if (c.id != id) c,
    ],
    loading: false,
  );
}

final conversationsProvider =
    NotifierProvider<ConversationsController, ConversationsState>(
      ConversationsController.new,
    );

final conversationProvider = Provider.family<Conversation?, String>((ref, id) {
  final items = ref.watch(conversationsProvider).items;
  for (final c in items) {
    if (c.id == id) return c;
  }
  return null;
});

/// A match that arrived later over the live connection (someone liked back). The main shell
/// shows a toast with a View action, not the full overlay, then clears it.
class LateMatchController extends Notifier<Conversation?> {
  @override
  Conversation? build() => null;

  void announce(Conversation conversation) => state = conversation;

  void clear() => state = null;
}

final lateMatchProvider = NotifierProvider<LateMatchController, Conversation?>(
  LateMatchController.new,
);

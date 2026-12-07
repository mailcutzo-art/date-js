/// [desiresShared] is a system line: its sender shared some desires (see `Desires`).
enum MessageKind {
  text,
  image,
  voice,
  video,
  desiresShared;

  /// Photos and videos: the kinds that can be view once.
  bool get isMedia => this == image || this == video;
}

enum MessageStatus { sending, sent, read }

class Message {
  const Message({
    required this.id,
    required this.fromMe,
    required this.kind,
    required this.sentAt,
    this.text = '',
    this.imageSeed,
    this.voiceSeconds,
    this.videoSeconds,
    this.viewOnce = false,
    this.openedAt,
    this.status = MessageStatus.sent,
  });

  final String id;
  final bool fromMe;
  final MessageKind kind;
  final DateTime sentAt;
  final String text;

  /// Seed of the generated artwork for [MessageKind.image] (the poster of a video). Null on a
  /// view-once message: the server hands the media out once, through `openMedia`.
  final int? imageSeed;

  /// Length of a [MessageKind.voice] note.
  final int? voiceSeconds;

  /// Length of a [MessageKind.video].
  final int? videoSeconds;

  /// The receiver can open the photo or video once; after that nobody can see it again.
  /// On by default for media.
  final bool viewOnce;

  /// When the receiver opened a view-once message; null while unopened.
  final DateTime? openedAt;
  final MessageStatus status;

  bool get opened => openedAt != null;

  Message copyWith({MessageStatus? status, DateTime? openedAt}) {
    return Message(
      id: id,
      fromMe: fromMe,
      kind: kind,
      sentAt: sentAt,
      text: text,
      imageSeed: imageSeed,
      voiceSeconds: voiceSeconds,
      videoSeconds: videoSeconds,
      viewOnce: viewOnce,
      openedAt: openedAt ?? this.openedAt,
      status: status ?? this.status,
    );
  }
}

/// A view-once photo or video, handed out by the server exactly once.
class OpenedMedia {
  const OpenedMedia({
    required this.kind,
    required this.seed,
    required this.openedAt,
    this.videoSeconds,
  });

  final MessageKind kind;
  final int seed;
  final DateTime openedAt;
  final int? videoSeconds;
}

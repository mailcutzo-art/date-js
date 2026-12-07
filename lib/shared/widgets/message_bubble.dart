import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/message.dart';
import '../../domain/security/message_safety.dart';
import 'photo_art.dart';

/// One chat message: text, photo, video or voice note, with a status tick on your own
/// messages (sending, sent, read). Bubbles are plain rounded rectangles: mine in Royal Purple,
/// theirs on the elevated surface. A view-once photo or video never shows its media here: the
/// receiver taps it ([onOpen]) to see it once, full screen. A received message that reads like
/// a scam (money, links, moving off the app) gets a warning under it. A
/// [MessageKind.desiresShared] line is drawn by the chat as a system line; here it falls back
/// to its text.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    this.showTime = false,
    this.onOpen,
    super.key,
  });

  final Message message;
  final bool showTime;

  /// Opens a received, unopened view-once message.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fromMe = message.fromMe;
    final background = fromMe ? colors.primary : colors.surfaceElevated;
    final foreground = fromMe ? colors.primaryForeground : colors.foreground;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(fromMe ? 16 : 4),
      bottomRight: Radius.circular(fromMe ? 4 : 16),
    );

    final Widget content = switch (message.kind) {
      MessageKind.text || MessageKind.desiresShared => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MeltSpace.s14,
          vertical: MeltSpace.s10,
        ),
        child: MeltText(
          message.text,
          color: foreground,
          variant: MeltTextVariant.p,
        ),
      ),
      MessageKind.image || MessageKind.video when message.viewOnce =>
        _ViewOnceTile(message: message, color: foreground, onOpen: onOpen),
      MessageKind.image => SizedBox(
        width: 220,
        height: 260,
        child: PhotoArt(seed: message.imageSeed ?? 0),
      ),
      MessageKind.video => _VideoPoster(message: message),
      MessageKind.voice => _VoiceNote(
        seconds: message.voiceSeconds ?? 0,
        color: foreground,
        seed: message.id.hashCode,
      ),
    };

    return Align(
      alignment: fromMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Column(
          crossAxisAlignment: fromMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Semantics(
              label: switch (message.kind) {
                _ when message.viewOnce => null, // the tile labels itself
                MessageKind.text || MessageKind.desiresShared => null,
                MessageKind.image => 'Photo',
                MessageKind.video => 'Video, ${message.videoSeconds}s',
                MessageKind.voice => 'Voice message, ${message.voiceSeconds}s',
              },
              child: ClipRRect(
                borderRadius: radius,
                child: ColoredBox(
                  color: message.kind.isMedia && !message.viewOnce
                      ? Colors.transparent
                      : background,
                  child: content,
                ),
              ),
            ),
            if (!fromMe && message.kind == MessageKind.text)
              if (scamWarning(scamSignals(message.text)) case final warning?)
                _ScamWarning(text: warning),
            if (showTime || fromMe)
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showTime)
                      MeltText(
                        _time(message.sentAt),
                        variant: MeltTextVariant.listDescription,
                      ),
                    if (fromMe) ...[
                      if (showTime) const SizedBox(width: 4),
                      _Tick(status: message.status),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _time(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.status});

  final MessageStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: switch (status) {
        MessageStatus.sending => 'Sending',
        MessageStatus.sent => 'Sent',
        MessageStatus.read => 'Read',
      },
      child: ExcludeSemantics(
        child: MeltIcon(
          status == MessageStatus.sent || status == MessageStatus.sending
              ? MeltIcons.check
              : MeltIcons.checkDouble,
          size: MeltIconSize.sm,
          color: status == MessageStatus.read
              ? colors.primaryText
              : colors.textSecondary,
        ),
      ),
    );
  }
}

class _VoiceNote extends StatefulWidget {
  const _VoiceNote({
    required this.seconds,
    required this.color,
    required this.seed,
  });

  final int seconds;
  final Color color;
  final int seed;

  @override
  State<_VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState extends State<_VoiceNote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds.clamp(1, 60)),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_c.isAnimating) {
      _c.stop();
    } else {
      _c.value = _c.isCompleted ? 0 : _c.value;
      _c.forward();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bars = List<double>.generate(
      24,
      (i) => 0.25 + ((widget.seed.abs() * (i + 3) * 2654435761) % 100) / 133,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MeltPressable(
            semanticLabel: _c.isAnimating ? 'Pause' : 'Play voice message',
            onTap: _toggle,
            child: SizedBox.square(
              dimension: 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: MeltIcon(
                    _c.isAnimating ? MeltIcons.pause : MeltIcons.play,
                    size: 16,
                    color: widget.color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              children: [
                for (var i = 0; i < bars.length; i++)
                  Container(
                    width: 3,
                    height: 8 + 18 * bars[i].clamp(0.0, 1.0),
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(
                        alpha: i / bars.length <= _c.value ? 1 : 0.4,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          MeltText(
            '0:${widget.seconds.toString().padLeft(2, '0')}',
            variant: MeltTextVariant.small,
            color: widget.color,
          ),
        ],
      ),
    );
  }
}

/// A view-once photo or video: never the media itself, only what state it is in.
class _ViewOnceTile extends StatelessWidget {
  const _ViewOnceTile({
    required this.message,
    required this.color,
    this.onOpen,
  });

  final Message message;
  final Color color;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final video = message.kind == MessageKind.video;
    final what = video ? 'Video' : 'Photo';
    final canOpen = !message.fromMe && !message.opened && onOpen != null;
    final status = message.fromMe
        ? (message.opened ? 'Opened' : 'Not opened yet')
        : (message.opened ? 'Opened' : 'Tap to view');
    final dim = message.opened ? 0.55 : 1.0;
    final tile = Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 36,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.7 * dim),
                  width: 2,
                ),
              ),
              child: Center(
                child: MeltIcon(
                  message.opened
                      ? MeltIcons.eyeOff
                      : (video ? MeltIcons.video : MeltIcons.image),
                  size: 16,
                  color: color.withValues(alpha: dim),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MeltText(
                  '$what · view once',
                  variant: MeltTextVariant.small,
                  color: color.withValues(alpha: dim),
                ),
                MeltText(
                  status,
                  variant: MeltTextVariant.listDescription,
                  color: color.withValues(alpha: 0.75 * dim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final label =
        'View-once ${what.toLowerCase()}, ${status.toLowerCase()}'
        '${canOpen ? '. Opens once, then it\'s gone' : ''}';
    if (!canOpen) {
      return Semantics(
        label: label,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: tile,
          ),
        ),
      );
    }
    return MeltPressable(
      semanticLabel: label,
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: tile,
      ),
    );
  }
}

/// A video kept in the chat (view once turned off): its poster, a play badge and the length.
class _VideoPoster extends StatelessWidget {
  const _VideoPoster({required this.message});

  final Message message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 260,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PhotoArt(seed: message.imageSeed ?? 0),
          const Center(
            child: SizedBox.square(
              dimension: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0x99000000),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: MeltIcon(MeltIcons.play, color: Colors.white),
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: MeltText(
              '0:${(message.videoSeconds ?? 0).toString().padLeft(2, '0')}',
              variant: MeltTextVariant.small,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScamWarning extends StatelessWidget {
  const _ScamWarning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        label: 'Safety tip: $text',
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: MeltIcon(
                  MeltIcons.alert,
                  size: MeltIconSize.sm,
                  color: colors.errorText,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: MeltText(
                  text,
                  variant: MeltTextVariant.listDescription,
                  color: colors.errorText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

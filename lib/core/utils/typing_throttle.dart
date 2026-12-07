import 'dart:async';

/// Turns keystrokes into realtime `typing` frames, at most one per [interval] (3 s):
///
/// * the first keystroke sends `typing: true` at once; while the user keeps typing, another
///   `true` goes out at most every [interval] as a keep-alive;
/// * clearing the field (or sending) sends `typing: false`, delayed to the end of the current
///   interval when a frame just went out, and dropped if typing resumes meanwhile;
/// * [dispose] (leaving the chat) clears a pending `true` at once, the one frame that may come
///   sooner, so the other person is never left with a stale "typing…".
class TypingThrottle {
  TypingThrottle({
    required this.send,
    this.interval = const Duration(seconds: 3),
  });

  final void Function(bool typing) send;
  final Duration interval;

  Timer? _cooldown;
  bool _want = false;
  bool _sent = false;

  /// A keystroke arrived during the cooldown (a keep-alive is due when it ends).
  bool _typedSince = false;

  /// The user typed ([typing] true) or the field is now empty / the message was sent.
  void update({required bool typing}) {
    _want = typing;
    if (_cooldown?.isActive ?? false) {
      if (typing) _typedSince = true;
      return; // settled when the cooldown ends
    }
    _emit();
  }

  void _emit() {
    if (!_want && !_sent) return; // nothing to take back
    send(_want);
    _sent = _want;
    _typedSince = false;
    _cooldown = Timer(interval, () {
      if (_want != _sent || (_want && _typedSince)) _emit();
    });
  }

  void dispose() {
    _cooldown?.cancel();
    _want = false;
    if (_sent) send(false);
    _sent = false;
  }
}

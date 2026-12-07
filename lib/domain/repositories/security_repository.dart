/// Something on the device the safety team should know about.
enum SecurityEventType {
  /// The OS reported a screenshot (iOS cannot block them, only tell).
  screenshot,

  /// The screen started being recorded, mirrored or captured.
  screenRecording,
}

/// Reports security events (`POST /security/events`). Best effort: never blocks the user.
abstract interface class SecurityRepository {
  Future<void> report(SecurityEventType type, {String? screen});
}

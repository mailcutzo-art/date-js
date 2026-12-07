import 'dart:math' as math;

import '../models/geo.dart';

/// Why an action was refused. [code] is the API error code (`api/openapi.yaml`), [status] the
/// HTTP status a server answers with, and [retryAt] when trying again can succeed.
class GuardrailViolation implements Exception {
  const GuardrailViolation(
    this.code,
    this.message, {
    this.status = 429,
    this.retryAt,
  });

  final String code;
  final String message;
  final int status;
  final DateTime? retryAt;

  @override
  String toString() => 'GuardrailViolation($code: $message)';
}

/// Signals the app reports about the device it runs on (`X-Device-Integrity`).
enum DeviceFlag {
  /// An emulator or simulator.
  emulator,

  /// Rooted (Android) or jailbroken (iOS).
  compromised,

  /// A debugger is attached to a release build.
  debugger,

  /// A hooking framework (Frida, Substrate, ...) is loaded.
  hooked;

  /// The header value: `emulator,compromised`.
  static String encode(Iterable<DeviceFlag> flags) =>
      flags.map((f) => f.name).join(',');

  static Set<DeviceFlag> decode(String? header) => {
    for (final part in (header ?? '').split(','))
      ?DeviceFlag.values.asNameMap()[part.trim()],
  };
}

/// The numbers behind every rule. One place, shared by the server and the demo app.
class GuardrailLimits {
  const GuardrailLimits({
    this.accountsPerDevice = 3,
    this.accountsWindow = const Duration(days: 30),
    this.signInsPerDevicePerDay = 6,
    this.otpRequestsPerPhone = 3,
    this.otpPhoneWindow = const Duration(minutes: 10),
    this.otpRequestsPerDevice = 5,
    this.otpDeviceWindow = const Duration(hours: 1),
    this.otpWrongAttempts = 5,
    this.otpLock = const Duration(minutes: 15),
    this.messagesPerMinute = 30,
    this.duplicateConversations = 5,
    this.duplicateWindow = const Duration(hours: 1),
    this.likesPerDay = 100,
    this.swipesPerMinute = 60,
    this.locationCooldown = const Duration(hours: 24),
    this.maxTravelKmh = 1000,
    this.bigMoveKm = 300,
    this.bigMoveCooldown = const Duration(days: 7),
    this.reportsToRestrict = 3,
  });

  /// Distinct accounts that may sign in on one device in [accountsWindow].
  final int accountsPerDevice;
  final Duration accountsWindow;

  /// Sign-ins (sessions created) on one device in 24 hours.
  final int signInsPerDevicePerDay;

  final int otpRequestsPerPhone;
  final Duration otpPhoneWindow;
  final int otpRequestsPerDevice;
  final Duration otpDeviceWindow;

  /// Wrong codes in a row before the phone number is locked for [otpLock].
  final int otpWrongAttempts;
  final Duration otpLock;

  final int messagesPerMinute;

  /// The same text sent to this many different conversations within [duplicateWindow] is spam.
  final int duplicateConversations;
  final Duration duplicateWindow;

  /// Likes a free member can send in 24 hours.
  final int likesPerDay;

  /// Swipes of any kind per minute; faster is a bot.
  final int swipesPerMinute;

  /// How often a member may update their location.
  final Duration locationCooldown;

  /// Faster than this between two location updates is a spoofed location.
  final double maxTravelKmh;

  /// A move further than this (another city, another country) is allowed once per
  /// [bigMoveCooldown]: people travel, location spoofers hop around.
  final double bigMoveKm;
  final Duration bigMoveCooldown;

  /// Distinct members reporting someone before they are hidden from discovery for review.
  final int reportsToRestrict;
}

/// Anti-abuse rules for a dating app: device sign-in ledger, OTP limits, message spam,
/// swipe limits, location updates and report-based restriction.
///
/// It keeps its state in memory. The fake server runs one for everyone, and the demo app
/// runs one for its single user. A production server keeps the same counters in a shared
/// store (for example Redis) keyed the same way.
class Guardrails {
  Guardrails({
    this.limits = const GuardrailLimits(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final GuardrailLimits limits;
  final DateTime Function() _clock;

  DateTime get _now => _clock();

  final _signIns = <String, List<(DateTime, String)>>{};
  final _otpByPhone = <String, List<DateTime>>{};
  final _otpByDevice = <String, List<DateTime>>{};
  final _otpWrong = <String, int>{};
  final _otpLockedUntil = <String, DateTime>{};
  final _sent = <String, List<DateTime>>{};
  final _texts = <String, List<(DateTime, String, String)>>{};
  final _likes = <String, List<DateTime>>{};
  final _swipes = <String, List<DateTime>>{};
  final _locations = <String, LocationFix>{};
  final _bigMoves = <String, DateTime>{};
  final _reports = <String, Set<String>>{};

  /// Devices refused any further sign-in.
  final Set<String> suspiciousDevices = {};

  /// Members flagged for review, with the reasons.
  final Map<String, Set<String>> flagged = {};

  void _flag(String userId, String reason) =>
      (flagged[userId] ??= {}).add(reason);

  List<DateTime> _recent(
    Map<String, List<DateTime>> log,
    String key,
    Duration window,
  ) {
    final cutoff = _now.subtract(window);
    return (log[key] ??= [])..removeWhere((t) => t.isBefore(cutoff));
  }

  // ------------------------------------------------------------------ device

  /// Refuses requests without a device id, and devices the app reported as emulated,
  /// rooted or jailbroken, debugged or hooked. [allowEmulators] is for local development.
  void checkDevice(
    String? deviceId,
    Set<DeviceFlag> flags, {
    bool allowEmulators = false,
  }) {
    if (deviceId == null || deviceId.length < 16) {
      throw const GuardrailViolation(
        'device_required',
        'Update the app and try again.',
        status: 400,
      );
    }
    final refused = {...flags};
    if (allowEmulators) refused.remove(DeviceFlag.emulator);
    if (refused.isNotEmpty) {
      throw GuardrailViolation(
        'device_not_allowed',
        'Melt can\'t run on this device (${DeviceFlag.encode(refused)}).',
        status: 403,
      );
    }
    if (suspiciousDevices.contains(deviceId)) {
      throw const GuardrailViolation(
        'device_suspicious',
        'Too many sign-ins on this device. It has been paused for review.',
        status: 403,
      );
    }
  }

  /// Records a sign-in of [userId] on [deviceId], or refuses it: too many different
  /// accounts, or too many sign-ins in a day, mark the device suspicious.
  void signIn(String deviceId, String userId) {
    if (suspiciousDevices.contains(deviceId)) {
      throw const GuardrailViolation(
        'device_suspicious',
        'Too many sign-ins on this device. It has been paused for review.',
        status: 403,
      );
    }
    final now = _now;
    final log = (_signIns[deviceId] ??= [])
      ..removeWhere((e) => e.$1.isBefore(now.subtract(limits.accountsWindow)));
    final accounts = {for (final e in log) e.$2, userId};
    final today = log
        .where((e) => !e.$1.isBefore(now.subtract(const Duration(days: 1))))
        .length;
    if (accounts.length > limits.accountsPerDevice ||
        today + 1 > limits.signInsPerDevicePerDay) {
      suspiciousDevices.add(deviceId);
      for (final account in accounts) {
        _flag(account, 'shared_device');
      }
      throw const GuardrailViolation(
        'device_suspicious',
        'Too many sign-ins on this device. It has been paused for review.',
        status: 403,
      );
    }
    log.add((now, userId));
  }

  // ------------------------------------------------------------------ OTP

  void otpRequest(String phone, String deviceId) {
    _otpLocked(phone);
    final byPhone = _recent(_otpByPhone, phone, limits.otpPhoneWindow);
    final byDevice = _recent(_otpByDevice, deviceId, limits.otpDeviceWindow);
    if (byPhone.length >= limits.otpRequestsPerPhone) {
      throw GuardrailViolation(
        'rate_limited',
        'Too many codes requested. Try again in a few minutes.',
        retryAt: byPhone.first.add(limits.otpPhoneWindow),
      );
    }
    if (byDevice.length >= limits.otpRequestsPerDevice) {
      throw GuardrailViolation(
        'rate_limited',
        'Too many codes requested from this device. Try again later.',
        retryAt: byDevice.first.add(limits.otpDeviceWindow),
      );
    }
    byPhone.add(_now);
    byDevice.add(_now);
  }

  /// Refuses a code check while [phone] is locked.
  void otpAttempt(String phone) => _otpLocked(phone);

  void otpResult(String phone, {required bool correct}) {
    if (correct) {
      _otpWrong.remove(phone);
      return;
    }
    final wrong = (_otpWrong[phone] ?? 0) + 1;
    if (wrong >= limits.otpWrongAttempts) {
      _otpWrong.remove(phone);
      _otpLockedUntil[phone] = _now.add(limits.otpLock);
    } else {
      _otpWrong[phone] = wrong;
    }
  }

  void _otpLocked(String phone) {
    final until = _otpLockedUntil[phone];
    if (until != null && _now.isBefore(until)) {
      throw GuardrailViolation(
        'otp_locked',
        'Too many wrong codes. Try again in a few minutes.',
        retryAt: until,
      );
    }
  }

  // ------------------------------------------------------------------ messages

  /// Refuses floods and the same text sent to many people (copy-paste spam).
  void message(String userId, String conversationId, String text) {
    final sent = _recent(_sent, userId, const Duration(minutes: 1));
    if (sent.length >= limits.messagesPerMinute) {
      throw GuardrailViolation(
        'rate_limited',
        'You\'re sending messages too fast. Take a breath.',
        retryAt: sent.first.add(const Duration(minutes: 1)),
      );
    }
    final norm = normalizeText(text);
    if (norm.length >= 12) {
      final now = _now;
      final log = (_texts[userId] ??= [])
        ..removeWhere(
          (e) => e.$1.isBefore(now.subtract(limits.duplicateWindow)),
        );
      final others = {
        for (final e in log)
          if (e.$3 == norm) e.$2,
      }..add(conversationId);
      if (others.length >= limits.duplicateConversations) {
        _flag(userId, 'copy_paste_spam');
        throw const GuardrailViolation(
          'spam_suspected',
          'This looks like the same message sent to many people. Write something '
              'personal instead.',
        );
      }
      log.add((now, conversationId, norm));
    }
    sent.add(_now);
  }

  // ------------------------------------------------------------------ swipes

  void swipe(String userId, {required bool like, bool premium = false}) {
    final swipes = _recent(_swipes, userId, const Duration(minutes: 1));
    if (swipes.length >= limits.swipesPerMinute) {
      _flag(userId, 'swipe_bot');
      throw GuardrailViolation(
        'rate_limited',
        'Slow down a little. Take a moment with each profile.',
        retryAt: swipes.first.add(const Duration(minutes: 1)),
      );
    }
    if (like && !premium) {
      final likes = _recent(_likes, userId, const Duration(days: 1));
      if (likes.length >= limits.likesPerDay) {
        throw GuardrailViolation(
          'like_limit',
          'You\'ve used today\'s likes. More tomorrow.',
          retryAt: likes.first.add(const Duration(days: 1)),
        );
      }
      likes.add(_now);
    }
    swipes.add(_now);
  }

  // ------------------------------------------------------------------ location

  /// The last accepted location of [userId].
  LocationFix? lastLocation(String userId) => _locations[userId];

  /// When [userId] may next update their location.
  DateTime? nextLocationUpdate(String userId) =>
      _locations[userId]?.at.add(limits.locationCooldown);

  /// Accepts a GPS fix, at most once per [GuardrailLimits.locationCooldown], and never a
  /// mocked fix, one that implies impossible travel since the last one, or a second move to
  /// another city within [GuardrailLimits.bigMoveCooldown].
  LocationFix location(String userId, GeoPoint point, {bool mocked = false}) {
    if (!point.isValid) {
      throw const GuardrailViolation(
        'validation_failed',
        'That location is not valid.',
        status: 422,
      );
    }
    if (mocked) {
      _flag(userId, 'mock_location');
      throw const GuardrailViolation(
        'location_mocked',
        'Turn off fake GPS apps to share your location.',
        status: 422,
      );
    }
    final now = _now;
    final last = _locations[userId];
    if (last != null) {
      final next = last.at.add(limits.locationCooldown);
      if (now.isBefore(next)) {
        throw GuardrailViolation(
          'location_cooldown',
          'You can update your location once a day.',
          retryAt: next,
        );
      }
      final hours = math.max(now.difference(last.at).inMinutes / 60, 1 / 60);
      final km = last.point.distanceKmTo(point);
      if (km / hours > limits.maxTravelKmh) {
        _flag(userId, 'impossible_travel');
        throw const GuardrailViolation(
          'location_implausible',
          'Your location changed too far, too fast.',
          status: 422,
        );
      }
      if (km > limits.bigMoveKm) {
        final lastMove = _bigMoves[userId];
        final allowed = lastMove?.add(limits.bigMoveCooldown);
        if (allowed != null && now.isBefore(allowed)) {
          _flag(userId, 'location_hopping');
          throw GuardrailViolation(
            'location_implausible',
            'Moving to another city is allowed once a week.',
            status: 422,
            retryAt: allowed,
          );
        }
        _bigMoves[userId] = now;
      }
    }
    return _locations[userId] = LocationFix(point.coarse(), now);
  }

  /// Restores a fix saved earlier (the demo app keeps it across launches).
  void restoreLocation(String userId, LocationFix fix) =>
      _locations[userId] = fix;

  // ------------------------------------------------------------------ reports

  void report(String reporterId, String reportedId) {
    if (reporterId == reportedId) return;
    final by = (_reports[reportedId] ??= {})..add(reporterId);
    if (by.length >= limits.reportsToRestrict) _flag(reportedId, 'reported');
  }

  /// Hidden from discovery until a moderator reviews the reports.
  bool isRestricted(String userId) =>
      (_reports[userId]?.length ?? 0) >= limits.reportsToRestrict;
}

/// Lower case, letters and digits only, single spaces: two messages that differ only in
/// punctuation or emoji count as the same text.
String normalizeText(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/security/guardrails.dart';
import '../utils/app_logger.dart';

/// What the native side found out about the device.
class DeviceIntegrity {
  const DeviceIntegrity(this.flags);

  static const clean = DeviceIntegrity({});

  final Set<DeviceFlag> flags;

  static DeviceIntegrity fromPlatform(Map<String, Object?> map) =>
      DeviceIntegrity({
        for (final flag in DeviceFlag.values)
          if (map[flag.name] == true) flag,
      });
}

/// Screen capture the OS told the app about. Android blocks capture outright
/// (`FLAG_SECURE`), so these come from iOS, which can only detect it.
enum CaptureEvent { screenshot, recordingStarted, recordingStopped }

/// The native security bridge (`android/.../MainActivity.kt`, `ios/Runner/AppDelegate.swift`).
abstract interface class DeviceSecurity {
  Future<DeviceIntegrity> check();

  Stream<CaptureEvent> captureEvents();
}

/// Talks to the `melt/security` channels. On platforms without them (desktop, web, tests)
/// the device counts as clean and nothing is captured.
class PlatformDeviceSecurity implements DeviceSecurity {
  static const _methods = MethodChannel('melt/security');
  static const _events = EventChannel('melt/security/events');

  static bool get _mobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<DeviceIntegrity> check() async {
    if (!_mobile) return DeviceIntegrity.clean;
    try {
      final map = await _methods.invokeMapMethod<String, Object?>('integrity');
      return map == null
          ? DeviceIntegrity.clean
          : DeviceIntegrity.fromPlatform(map);
    } on PlatformException catch (e) {
      AppLogger.warning('Integrity check failed: $e', tag: 'Security');
      return DeviceIntegrity.clean;
    } on MissingPluginException {
      return DeviceIntegrity.clean;
    }
  }

  @override
  Stream<CaptureEvent> captureEvents() {
    if (!_mobile) return const Stream.empty();
    return _events
        .receiveBroadcastStream()
        .map(
          (event) => switch (event) {
            'screenshot' => CaptureEvent.screenshot,
            'recording_started' => CaptureEvent.recordingStarted,
            'recording_stopped' => CaptureEvent.recordingStopped,
            _ => null,
          },
        )
        .where((e) => e != null)
        .cast<CaptureEvent>()
        .handleError((Object e) {
          AppLogger.warning('Capture events failed: $e', tag: 'Security');
        });
  }
}

/// For tests: a fixed verdict and events pushed by hand.
class FakeDeviceSecurity implements DeviceSecurity {
  FakeDeviceSecurity([this.integrity = DeviceIntegrity.clean]);

  DeviceIntegrity integrity;
  final _events = StreamController<CaptureEvent>.broadcast();

  void emit(CaptureEvent event) => _events.add(event);

  @override
  Future<DeviceIntegrity> check() async => integrity;

  @override
  Stream<CaptureEvent> captureEvents() => _events.stream;
}

/// Which device flags stop the app. Release builds refuse every flag: no emulators, no
/// rooted or jailbroken phones, no debugger, no hooking frameworks. Debug and profile builds
/// let developers work on emulators unless built with `--dart-define=STRICT_DEVICE=true`.
class DevicePolicy {
  const DevicePolicy({this.release = kReleaseMode, this.strict = _strict});

  static const _strict = bool.fromEnvironment('STRICT_DEVICE');

  final bool release;
  final bool strict;

  Set<DeviceFlag> blocking(DeviceIntegrity integrity) =>
      release || strict ? integrity.flags : const {};
}

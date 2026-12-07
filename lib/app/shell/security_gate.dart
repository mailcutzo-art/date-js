import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../core/security/device_security.dart';
import '../../design_system/design_system.dart';
import '../../domain/repositories/security_repository.dart';
import '../../domain/security/guardrails.dart';
import '../providers/device_providers.dart';
import '../providers/repository_providers.dart';
import 'root_shell.dart';

/// Keeps the app closed on a device the [DevicePolicy] refuses, and covers it while the
/// screen is being recorded or mirrored. Screenshots and recordings are blocked natively
/// (Android `FLAG_SECURE`, an iOS secure layer); this is the second line: what iOS can only
/// detect, it reacts to, and every attempt is reported.
class SecurityGate extends ConsumerStatefulWidget {
  const SecurityGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SecurityGate> createState() => _SecurityGateState();
}

class _SecurityGateState extends ConsumerState<SecurityGate> {
  StreamSubscription<CaptureEvent>? _capture;
  bool _recording = false;

  @override
  void initState() {
    super.initState();
    _capture = ref
        .read(deviceSecurityProvider)
        .captureEvents()
        .listen(_onCapture);
  }

  @override
  void dispose() {
    unawaited(_capture?.cancel());
    super.dispose();
  }

  void _onCapture(CaptureEvent event) {
    final security = ref.read(securityRepositoryProvider);
    switch (event) {
      case CaptureEvent.screenshot:
        unawaited(security.report(SecurityEventType.screenshot));
        ref
            .read(toastControllerProvider)
            .show(
              'Screenshots aren\'t allowed',
              description:
                  'Melt protects everyone\'s photos and chats. Repeated '
                  'attempts are reviewed.',
              variant: ToastVariant.destructive,
            );
      case CaptureEvent.recordingStarted:
        unawaited(security.report(SecurityEventType.screenRecording));
        setState(() => _recording = true);
      case CaptureEvent.recordingStopped:
        setState(() => _recording = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = ref.watch(deviceBlockProvider);
    if (blocked.isNotEmpty) return DeviceBlockedScreen(flags: blocked);
    return Stack(
      fit: StackFit.expand,
      children: [widget.child, if (_recording) const CaptureShield()],
    );
  }
}

/// Covers everything while the screen is recorded, mirrored or captured.
class CaptureShield extends StatelessWidget {
  const CaptureShield({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      child: SafeArea(
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: const InlineState(
              icon: MeltIcons.eyeOff,
              title: 'Screen recording is on',
              body:
                  'To protect everyone on $kAppName, the app is hidden while your '
                  'screen is recorded or mirrored. Stop recording to continue.',
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the app on a refused device. There is nothing to tap through.
class DeviceBlockedScreen extends StatelessWidget {
  const DeviceBlockedScreen({required this.flags, super.key});

  final Set<DeviceFlag> flags;

  static String reason(DeviceFlag flag) => switch (flag) {
    DeviceFlag.emulator => 'It looks like an emulator or simulator.',
    DeviceFlag.compromised => 'The device is rooted or jailbroken.',
    DeviceFlag.debugger => 'A debugger is attached.',
    DeviceFlag.hooked => 'An app is modifying $kAppName while it runs.',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(MeltSpace.xl2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const InlineState(
                  icon: MeltIcons.lock,
                  title: '$kAppName can\'t run on this device',
                  body:
                      'To keep members safe from fake accounts and scams, $kAppName '
                      'only runs on unmodified phones.',
                  announce: true,
                ),
                for (final flag in flags)
                  Padding(
                    padding: const EdgeInsets.only(bottom: MeltSpace.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 10),
                          child: MeltIcon(
                            MeltIcons.alert,
                            size: MeltIconSize.md,
                            color: colors.errorText,
                          ),
                        ),
                        Expanded(
                          child: MeltText(
                            reason(flag),
                            variant: MeltTextVariant.small,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

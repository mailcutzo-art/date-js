import 'package:flutter/widgets.dart';
import 'package:haptic_feedback/haptic_feedback.dart';

/// Semantic haptics (ported from the Android `Haptics` object).
enum MeltHaptic {
  selection,
  impactLight,
  impactMedium,
  success,
  warning,
  gestureThreshold,
  longPress,
  keyboardTap,
}

abstract interface class MeltHapticsPlayer {
  void play(MeltHaptic haptic);
}

/// Plays nothing (tests, unsupported devices).
class NoopHaptics implements MeltHapticsPlayer {
  const NoopHaptics();

  @override
  void play(MeltHaptic haptic) {}
}

/// Platform haptics. On Android the system `HapticFeedbackConstants` are used so the feel
/// matches the native app (CONFIRM, REJECT, ...); it honours the user's haptic setting.
class PlatformHaptics implements MeltHapticsPlayer {
  const PlatformHaptics();

  @override
  void play(MeltHaptic haptic) {
    final type = switch (haptic) {
      MeltHaptic.selection => HapticsType.selection,
      MeltHaptic.impactLight => HapticsType.light,
      MeltHaptic.impactMedium => HapticsType.medium,
      MeltHaptic.success => HapticsType.success,
      MeltHaptic.warning => HapticsType.warning,
      MeltHaptic.gestureThreshold => HapticsType.rigid,
      MeltHaptic.longPress => HapticsType.heavy,
      MeltHaptic.keyboardTap => HapticsType.soft,
    };
    Haptics.vibrate(type, useAndroidHapticConstants: true).ignore();
  }
}

/// Provides the haptics player to the tree (defaults to [PlatformHaptics]).
class MeltHapticsScope extends InheritedWidget {
  const MeltHapticsScope({
    required this.player,
    required super.child,
    super.key,
  });

  final MeltHapticsPlayer player;

  static MeltHapticsPlayer of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MeltHapticsScope>()?.player ??
      const PlatformHaptics();

  @override
  bool updateShouldNotify(MeltHapticsScope oldWidget) =>
      player != oldWidget.player;
}

extension MeltHapticsContext on BuildContext {
  void haptic(MeltHaptic haptic) => MeltHapticsScope.of(this).play(haptic);
}

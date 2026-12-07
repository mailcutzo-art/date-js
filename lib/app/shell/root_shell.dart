import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/design_system.dart';
import '../providers/clock_provider.dart';
import 'refusals.dart';
import 'security_gate.dart';

/// App-wide toast queue; the root shell mounts it above every route and dialog.
final toastControllerProvider = Provider<ToastController>((ref) {
  final controller = ToastController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// The one toast for a backend call that failed (offline, server down, session gone). Pass
/// the [error] so a refusal (a limit, a spam or location check) says what happened instead.
void showOfflineToast(WidgetRef ref, [Object? error]) {
  final refusal = error == null
      ? null
      : refusalMessage(error, now: ref.read(clockProvider)());
  ref
      .read(toastControllerProvider)
      .show(
        refusal?.title ?? 'Could not reach Melt',
        description:
            refusal?.description ?? 'Check your connection and try again.',
        variant: ToastVariant.destructive,
      );
}

/// Wraps the navigator: toasts above everything, and the [SecurityGate] (device checks,
/// screen-capture shield). Session, connectivity and lifecycle hooks
/// belong here as the app grows.
class RootShell extends ConsumerWidget {
  const RootShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ToastHost(
      controller: ref.watch(toastControllerProvider),
      child: SecurityGate(child: child),
    );
  }
}

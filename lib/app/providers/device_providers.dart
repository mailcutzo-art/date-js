import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/security/device_security.dart';
import '../../domain/security/guardrails.dart';

final deviceSecurityProvider = Provider<DeviceSecurity>(
  (ref) => PlatformDeviceSecurity(),
);

final devicePolicyProvider = Provider<DevicePolicy>(
  (ref) => const DevicePolicy(),
);

/// Checked once per launch. The API also receives the flags (`X-Device-Integrity`) and
/// refuses the device itself.
final deviceIntegrityProvider = FutureProvider<DeviceIntegrity>(
  (ref) => ref.watch(deviceSecurityProvider).check(),
);

/// The flags that keep the app closed on this device; empty when it may run.
final deviceBlockProvider = Provider<Set<DeviceFlag>>((ref) {
  final integrity = ref.watch(deviceIntegrityProvider).value;
  if (integrity == null) return const {};
  return ref.watch(devicePolicyProvider).blocking(integrity);
});

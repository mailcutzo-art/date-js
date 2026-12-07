import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A random id for this install, sent as `X-Device-Id` so the server can tell how many
/// accounts sign in on one device. It identifies the install, not the person, and is never
/// derived from hardware ids.
abstract interface class DeviceIdStore {
  Future<String> read();
}

String newDeviceId([Random? random]) {
  final r = random ?? Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Keychain / Keystore backed, so it survives sign-out (and on iOS, reinstalls).
class SecureDeviceIdStore implements DeviceIdStore {
  static const _key = 'melt.device';
  final _storage = const FlutterSecureStorage();
  Future<String>? _id;

  @override
  Future<String> read() => _id ??= _load();

  Future<String> _load() async {
    final saved = await _storage.read(key: _key);
    if (saved != null && saved.length >= 16) return saved;
    final id = newDeviceId();
    await _storage.write(key: _key, value: id);
    return id;
  }
}

/// For tests and tools: one random id per instance, or the [id] given.
class MemoryDeviceIdStore implements DeviceIdStore {
  MemoryDeviceIdStore([String? id]) : id = id ?? newDeviceId();

  final String id;

  @override
  Future<String> read() async => id;
}

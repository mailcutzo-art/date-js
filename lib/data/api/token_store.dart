import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The tokens of a signed-in session.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;

  Map<String, Object?> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'userId': userId,
  };

  static AuthTokens fromJson(Map<String, Object?> json) => AuthTokens(
    accessToken: json['accessToken']! as String,
    refreshToken: json['refreshToken']! as String,
    userId: json['userId']! as String,
  );
}

/// Where the session survives app restarts.
abstract interface class TokenStore {
  Future<AuthTokens?> read();

  /// Saves [tokens], or forgets them when null.
  Future<void> write(AuthTokens? tokens);
}

/// Keychain / Keystore backed: refresh tokens never go to plain preferences.
class SecureTokenStore implements TokenStore {
  static const _key = 'melt.session';
  final _storage = const FlutterSecureStorage();

  @override
  Future<AuthTokens?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    return AuthTokens.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> write(AuthTokens? tokens) => tokens == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
}

/// For tests and tools.
class MemoryTokenStore implements TokenStore {
  AuthTokens? tokens;

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> write(AuthTokens? tokens) async => this.tokens = tokens;
}

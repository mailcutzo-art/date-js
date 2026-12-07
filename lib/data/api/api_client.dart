import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/security/guardrails.dart';
import 'device_identity.dart';
import 'token_store.dart';

/// A non-2xx answer from the Melt API (`{"error": {"code", "message"}}`).
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message, {this.retryAt});

  final int status;
  final String code;
  final String message;

  /// When a refused action (`429`, `location_cooldown`) can be tried again.
  final DateTime? retryAt;

  @override
  String toString() => 'ApiException($status $code: $message)';
}

/// JSON over HTTP to the Melt API (`api/openapi.yaml`). Adds the bearer token and the device
/// headers (`X-Device-Id`, `X-Device-Integrity`), and on `401 token_expired` refreshes once
/// and retries.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokens,
    DeviceIdStore? device,
    this.integrity,
    HttpClient? http,
  }) : device = device ?? MemoryDeviceIdStore(),
       _http = http ?? HttpClient();

  /// e.g. `http://10.0.2.2:8080/v1`.
  final Uri baseUrl;
  final TokenStore tokens;
  final DeviceIdStore device;

  /// What the app found out about the device (emulator, rooted, ...); none when null.
  final Future<Set<DeviceFlag>> Function()? integrity;
  final HttpClient _http;

  /// The headers that identify this install and what the app found out about the device.
  Future<Map<String, String>> deviceHeaders() async => {
    'X-Device-Id': await device.read(),
    'X-Device-Integrity': DeviceFlag.encode(await integrity?.call() ?? {}),
  };

  AuthTokens? _session;
  bool _loaded = false;
  Future<bool>? _refreshing;

  Future<AuthTokens?> session() async {
    if (!_loaded) {
      _session = await tokens.read();
      _loaded = true;
    }
    return _session;
  }

  Future<void> setSession(AuthTokens? session) async {
    _session = session;
    _loaded = true;
    await tokens.write(session);
  }

  /// Saves the tokens of an `AuthSession` response.
  Future<AuthTokens> saveSession(Map<String, Object?> json) async {
    final session = AuthTokens(
      accessToken: json['accessToken']! as String,
      refreshToken: json['refreshToken']! as String,
      userId: json['userId']! as String,
    );
    await setSession(session);
    return session;
  }

  Uri realtimeUri() =>
      _uri('/realtime')
          .replace(scheme: baseUrl.scheme == 'https' ? 'wss' : 'ws');

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _call('GET', path, query: query);

  Future<Object?> post(String path, [Object? body]) =>
      _call('POST', path, body: body);

  Future<Object?> put(String path, Object body) =>
      _call('PUT', path, body: body);

  Future<Object?> delete(String path) => _call('DELETE', path);

  /// Swaps the refresh token for new tokens; false (and signed out) when it was refused.
  /// Concurrent callers share one request, since refresh tokens rotate.
  Future<bool> refresh() async {
    final current = await session();
    if (current == null) return false;
    return _refreshing ??= _refresh(current)
        .whenComplete(() => _refreshing = null);
  }

  Future<bool> _refresh(AuthTokens current) async {
    try {
      final json = await _call(
        'POST',
        '/auth/refresh',
        body: {'refreshToken': current.refreshToken},
        retry: false,
      );
      await saveSession(json! as Map<String, Object?>);
      return true;
    } on ApiException {
      // shortcut: the app is not told the session is gone; calls keep failing until the user
      // signs out. Upgrade: push a "signed out" event to SessionController.
      await setSession(null);
      return false;
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      baseUrl.replace(path: '${baseUrl.path}$path', queryParameters: query);

  Future<Object?> _call(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool retry = true,
  }) async {
    final current = await session();
    final request = await _http.openUrl(method, _uri(path, query));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    for (final MapEntry(:key, :value) in (await deviceHeaders()).entries) {
      request.headers.set(key, value);
    }
    if (current != null) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${current.accessToken}',
      );
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    final json = text.isEmpty ? null : jsonDecode(text);
    if (response.statusCode < 400) return json;

    final error = json is Map ? json['error'] : null;
    final exception = ApiException(
      response.statusCode,
      error is Map ? '${error['code']}' : 'http_${response.statusCode}',
      error is Map ? '${error['message']}' : text,
      retryAt: error is Map && error['retryAt'] is String
          ? DateTime.tryParse(error['retryAt'] as String)?.toLocal()
          : null,
    );
    if (exception.code == 'token_expired' && retry && await refresh()) {
      return _call(method, path, body: body, query: query, retry: false);
    }
    throw exception;
  }
}

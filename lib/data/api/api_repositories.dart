import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../domain/models/conversation.dart';
import '../../domain/models/desires.dart';
import '../../domain/models/geo.dart';
import '../../domain/models/message.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/report_reason.dart';
import '../../domain/models/swipe.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/repositories/desires_repository.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/security_repository.dart';
import 'api_client.dart';
import 'api_json.dart';

/// The repositories over the Melt API (`api/openapi.yaml`, realtime in `api/README.md`).

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> requestOtp(String phone) =>
      _api.post('/auth/otp/request', {'phone': phone});

  @override
  Future<AuthResult?> verifyOtp(String phone, String code) async {
    final Object? json;
    try {
      json = await _api.post('/auth/otp/verify', {
        'phone': phone,
        'code': code,
      });
    } on ApiException catch (e) {
      if (e.code == 'invalid_code') return null;
      rethrow;
    }
    return _signedIn(json! as Json);
  }

  Future<AuthResult> _signedIn(Json json) async {
    final session = await _api.saveSession(json);
    return AuthResult(
      userId: session.userId,
      onboarded: json['onboarded'] == true,
    );
  }

  /// `POST /auth/google` needs an ID token from the Google Sign-In SDK, which the app does
  /// not include yet.
  @override
  Future<AuthResult> signInWithGoogle() =>
      throw UnsupportedError('Google Sign-In is not set up');

  @override
  Future<AuthResult?> restore() async {
    final session = await _api.session();
    if (session == null) return null;
    // Whether setup was finished comes from GET /me.
    return AuthResult(userId: session.userId, onboarded: true);
  }

  /// Forgets the session even when the server cannot be told.
  @override
  Future<void> signOut() async {
    final session = await _api.session();
    try {
      if (session != null) {
        await _api.post('/auth/logout', {'refreshToken': session.refreshToken});
      }
    } on Object {
      // Offline: the refresh token expires on its own.
    } finally {
      await _api.setSession(null);
    }
  }
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);

  final ApiClient _api;

  @override
  Future<Account?> fetchMe() async {
    try {
      return _account(await _api.get('/me'));
    } on ApiException catch (e) {
      if (e.code == 'profile_not_found') return null;
      rethrow;
    }
  }

  @override
  Future<Account> saveMe(
    Profile me,
    Preferences preferences, {
    DateTime? birthday,
  }) async {
    final profile = profileToJson(me)
      ..remove('id')
      ..remove('age')
      ..remove('city') // set by the server from the shared location
      ..remove('distanceKm');
    if (birthday != null) {
      profile['birthday'] = dateToJson(birthday).substring(0, 10);
    }
    return _account(
      await _api.put('/me', {
        'profile': profile,
        'preferences': preferencesToJson(preferences),
      }),
    );
  }

  Account _account(Object? json) {
    final j = json! as Json;
    return Account(
      me: profileFromJson(j['profile']! as Json),
      preferences: preferencesFromJson(j['preferences']! as Json),
      premium: j['premium'] == true,
      location: locationStatusFromJson(j['location']),
    );
  }

  @override
  Future<LocationStatus> updateLocation(
    GeoPoint point, {
    bool mocked = false,
  }) async => locationStatusFromJson(
    await _api.put('/me/location', locationToJson(point, mocked: mocked)),
  )!;

  @override
  Future<void> deleteAccount() async {
    await _api.delete('/me');
    await _api.setSession(null);
  }
}

class ApiDiscoveryRepository implements DiscoveryRepository {
  ApiDiscoveryRepository(this._api);

  final ApiClient _api;

  List<Profile> _profiles(Object? json) => [
    for (final p in ((json! as Json)['profiles']! as List).cast<Json>())
      profileFromJson(p),
  ];

  @override
  Future<List<Profile>> fetchDeck(Preferences prefs) async => _profiles(
    await _api.get(
      '/discover',
      query: {
        for (final MapEntry(:key, :value) in preferencesToJson(prefs).entries)
          key: value is List ? value.join(',') : '$value',
      },
    ),
  );

  @override
  Future<List<Profile>> fetchLikesYou() async =>
      _profiles(await _api.get('/likes'));

  /// [premium] is the server's call here; the parameter only serves the demo repository.
  @override
  Future<SwipeOutcome> swipe(
    Profile profile,
    SwipeAction action, {
    required bool premium,
  }) async {
    final Json json;
    try {
      json = await _api.post('/swipes', {
        'profileId': profile.id,
        'action': snake(action.name),
      }) as Json;
    } on ApiException catch (e) {
      if (e.code == 'super_like_limit') {
        return const SwipeOutcome(matched: false, limitReached: true);
      }
      rethrow;
    }
    final conversation = json['conversation'] as Json?;
    final myId = (await _api.session())?.userId ?? '';
    return SwipeOutcome(
      matched: json['matched'] == true,
      conversation: conversation == null
          ? null
          : conversationFromJson(conversation, myId: myId),
    );
  }
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this._api);

  final ApiClient _api;

  Future<String> _myId() async => (await _api.session())?.userId ?? '';

  String _path(String conversationId) =>
      '/conversations/${Uri.encodeComponent(conversationId)}';

  @override
  Future<List<Conversation>> loadConversations() async {
    final json = await _api.get('/conversations') as Json;
    final myId = await _myId();
    return [
      for (final c in (json['conversations']! as List).cast<Json>())
        conversationFromJson(c, myId: myId),
    ];
  }

  @override
  Future<Message> send(String conversationId, Message message) async {
    final json = await _api.post(
      '${_path(conversationId)}/messages',
      messageToInput(message),
    );
    return messageFromJson(json! as Json, myId: await _myId());
  }

  @override
  Future<void> markRead(String conversationId) =>
      _api.post('${_path(conversationId)}/read');

  @override
  Future<OpenedMedia> openMedia(
    String conversationId,
    String messageId,
  ) async => openedMediaFromJson(
    await _api.post(
      '${_path(conversationId)}/messages/'
      '${Uri.encodeComponent(messageId)}/open',
    ) as Json,
  );

  /// The socket [events] holds open, used to send client frames.
  WebSocket? _socket;

  @override
  void sendTyping(String conversationId, {required bool typing}) {
    final ws = _socket;
    if (ws == null || ws.readyState != WebSocket.open) return;
    ws.add(
      jsonEncode({
        'type': 'typing',
        'conversationId': conversationId,
        'typing': typing,
      }),
    );
  }

  @override
  Future<void> report(String profileId, ReportReason reason) => _api.post(
    '/reports',
    {'profileId': profileId, 'reason': snake(reason.name)},
  );

  @override
  Future<void> block(String profileId) =>
      _api.post('/blocks', {'profileId': profileId});

  @override
  Future<void> unmatch(String conversationId) =>
      _api.delete(_path(conversationId));

  /// One WebSocket while listened to; reconnects with backoff (1 s doubling to 30 s) and
  /// sends [Reconnected] after each reconnect so the list reloads what it missed.
  @override
  Stream<ChatEvent> events() {
    WebSocket? socket;
    var closed = false;
    late final StreamController<ChatEvent> out;

    Future<void> run() async {
      var delay = const Duration(seconds: 1);
      var connectedBefore = false;
      while (!closed) {
        try {
          final session = await _api.session();
          if (session == null) return;
          final ws = socket = await WebSocket.connect(
            _api.realtimeUri().toString(),
            headers: {
              ...await _api.deviceHeaders(),
              HttpHeaders.authorizationHeader: 'Bearer ${session.accessToken}',
            },
          );
          if (closed) return unawaited(ws.close());
          _socket = ws;
          if (connectedBefore) out.add(const Reconnected());
          connectedBefore = true;
          delay = const Duration(seconds: 1);
          await for (final raw in ws) {
            final event = _event(
              jsonDecode(raw as String) as Json,
              session.userId,
            );
            if (event != null) out.add(event);
          }
        } on WebSocketException {
          // Usually a refused upgrade (expired token): refresh before the next try.
          try {
            if (!await _api.refresh()) return; // refused: signed out
          } on Object {
            // Offline: retry below.
          }
        } on Object {
          // Offline or the server restarted: retry below.
        }
        if (closed) return;
        await Future<void>.delayed(delay);
        delay = Duration(seconds: min(delay.inSeconds * 2, 30));
      }
    }

    Future<void> connect() async {
      try {
        await run();
      } finally {
        unawaited(out.close());
      }
    }

    out = StreamController<ChatEvent>(
      onListen: () => unawaited(connect()),
      onCancel: () {
        closed = true;
        _socket = null;
        return socket?.close();
      },
    );
    return out.stream;
  }

  ChatEvent? _event(Json j, String myId) {
    final id = j['conversationId'] as String? ?? '';
    return switch (j['type']) {
      'message.created' => MessageReceived(
        id,
        messageFromJson(j['message']! as Json, myId: myId),
      ),
      'typing' => TypingChanged(id, typing: j['typing'] == true),
      'conversation.read' => ConversationRead(id),
      'match.created' => MatchCreated(
        conversationFromJson(j['conversation']! as Json, myId: myId),
      ),
      'conversation.removed' => ConversationRemoved(id),
      'message.opened' => MessageOpened(
        id,
        j['messageId']! as String,
        DateTime.parse(j['openedAt']! as String).toLocal(),
      ),
      _ => null, // events this app version does not know
    };
  }
}

class ApiDesiresRepository implements DesiresRepository {
  ApiDesiresRepository(this._api);

  final ApiClient _api;

  String _path(String conversationId) =>
      '/conversations/${Uri.encodeComponent(conversationId)}';

  Future<String> _myId() async => (await _api.session())?.userId ?? '';

  @override
  Future<Desires> fetchMine() async =>
      desiresFromJson(await _api.get('/me/desires') as Json);

  @override
  Future<Desires> saveMine(Desires desires) async => desiresFromJson(
    await _api.put('/me/desires', desiresToJson(desires)) as Json,
  );

  @override
  Future<void> deleteMine() => _api.delete('/me/desires');

  @override
  Future<SharedDesires> forConversation(String conversationId) async {
    final json = await _api.get(_path(conversationId)) as Json;
    return sharedDesiresFromJson(json['desires'] as Json?);
  }

  @override
  Future<ShareOutcome> share(
    String conversationId,
    Set<String> groupIds,
  ) async {
    final json = await _api.put('${_path(conversationId)}/desires', {
      'groups': [...groupIds],
    }) as Json;
    final message = json['message'] as Json?;
    return ShareOutcome(
      desires: sharedDesiresFromJson(json['desires'] as Json?),
      message: message == null
          ? null
          : messageFromJson(message, myId: await _myId()),
    );
  }
}

class ApiSecurityRepository implements SecurityRepository {
  ApiSecurityRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> report(SecurityEventType type, {String? screen}) async {
    try {
      await _api.post('/security/events', {
        'type': snake(type.name),
        'screen': ?screen,
      });
    } on Object {
      // Best effort: offline or refused, the user is never blocked by a report.
    }
  }
}

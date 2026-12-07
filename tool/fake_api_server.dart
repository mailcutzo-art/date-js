// A local stand-in for the Melt backend: the REST routes of `api/openapi.yaml` and the
// realtime socket of `api/README.md`, in memory. The demo profiles are bots: the ones who
// "like you" match at once, verified ones like back a moment later, and every bot reads,
// types and answers messages.
//
//   dart run tool/fake_api_server.dart [port]     (default 8080; OTP is 123456)
//
// Pure Dart (dart:io), no Flutter: tests start it in-process with FakeApiServer.start().
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:date_js/data/api/api_json.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/preferences.dart';
import 'package:date_js/domain/models/profile.dart';

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8080 : int.parse(args.first);
  final server = await FakeApiServer.start(
    port: port,
    address: InternetAddress.anyIPv4,
  );
  stdout.writeln(
    'Melt fake API on http://localhost:${server.port}/v1 (OTP $kOtp)\n'
    'Run the app with --dart-define=API_BASE_URL=http://<host>:${server.port}/v1\n'
    '(Android emulator host: 10.0.2.2). Ctrl+C to stop.',
  );
}

const kOtp = '123456';

const _replies = [
  'Haha, I like that. Tell me more?',
  'Okay you have my attention.',
  'We should definitely get coffee this week.',
  'That is such a good answer.',
  'Honestly same.',
];

class _Error implements Exception {
  const _Error(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;
}

class _User {
  _User(this.id, this.login);
  final String id;
  final String login;
  Json? profile;
  DateTime? birthday;
  Json preferences = preferencesToJson(const Preferences());
  final swiped = <String>{};
  final blocked = <String>{};
  int superLikes = 0;
}

class _Conversation {
  _Conversation(this.id, this.userId, this.bot);
  final String id;
  final String userId;
  final Profile bot;
  final matchedAt = DateTime.now();
  final messages = <Json>[];
  int unread = 0;
}

class FakeApiServer {
  FakeApiServer._(this._server, this.botDelay);

  static Future<FakeApiServer> start({
    int port = 0,
    Object? address,
    Duration botDelay = const Duration(milliseconds: 1200),
  }) async {
    final server = await HttpServer.bind(
      address ?? InternetAddress.loopbackIPv4,
      port,
    );
    final api = FakeApiServer._(server, botDelay);
    server.listen(api._handle);
    return api;
  }

  final HttpServer _server;

  /// How long bots take to read, then to answer.
  final Duration botDelay;

  int get port => _server.port;

  final _users = <String, _User>{};
  final _access = <String, String>{}; // token -> user id
  final _expired = <String>{};
  final _refresh = <String, String>{};
  final _conversations = <String, _Conversation>{};
  final _sockets = <String, Set<WebSocket>>{};
  final _bots = {for (final p in kDemoProfiles) p.id: p};
  final _random = Random.secure();
  var _seq = 0;

  String _id(String prefix) => '$prefix${++_seq}';

  String _token() =>
      base64Url.encode([for (var i = 0; i < 24; i++) _random.nextInt(256)]);

  /// Whether [userId] has a realtime socket open.
  bool isOnline(String userId) => _sockets[userId]?.isNotEmpty ?? false;

  /// Makes every access token answer `401 token_expired` (to exercise refresh).
  void expireAccessTokens() {
    _expired.addAll(_access.keys);
    _access.clear();
  }

  Future<void> close() async {
    for (final sockets in _sockets.values) {
      for (final ws in sockets) {
        await ws.close();
      }
    }
    await _server.close(force: true);
  }

  // ---------------------------------------------------------------- plumbing

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      final segments = req.uri.pathSegments;
      if (segments.isEmpty || segments.first != 'v1') {
        throw const _Error(404, 'not_found', 'Unknown route');
      }
      final path = segments.skip(1).toList();
      if (path.join('/') == 'realtime') {
        final user = _auth(req);
        final ws = await WebSocketTransformer.upgrade(req);
        final sockets = _sockets.putIfAbsent(user.id, () => {})..add(ws);
        ws.listen((_) {}, onDone: () => sockets.remove(ws));
        return;
      }
      final text = await utf8.decoder.bind(req).join();
      final body = text.isEmpty ? const <String, Object?>{} : jsonDecode(text);
      if (body is! Json) throw const _Error(400, 'bad_request', 'JSON object');
      final (status, json) = await _route(req, path, body);
      res.statusCode = status;
      if (json != null) {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode(json));
      }
    } on _Error catch (e) {
      res
        ..statusCode = e.status
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'error': {'code': e.code, 'message': e.message},
          }),
        );
    } on FormatException catch (e) {
      res
        ..statusCode = 400
        ..write(
          jsonEncode({
            'error': {'code': 'bad_request', 'message': e.message},
          }),
        );
    }
    await res.close();
  }

  _User _auth(HttpRequest req) {
    final header = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
    final token = header.startsWith('Bearer ') ? header.substring(7) : '';
    final user = _users[_access[token]];
    if (user != null) return user;
    if (_expired.contains(token)) {
      throw const _Error(401, 'token_expired', 'Refresh and retry');
    }
    throw const _Error(401, 'unauthorized', 'Sign in first');
  }

  Json _session(_User user) {
    final access = _token();
    final refresh = _token();
    _access[access] = user.id;
    _refresh[refresh] = user.id;
    return {
      'accessToken': access,
      'refreshToken': refresh,
      'expiresIn': 3600,
      'userId': user.id,
      'onboarded': user.profile != null,
    };
  }

  _User _login(String login) {
    for (final u in _users.values) {
      if (u.login == login) return u;
    }
    final user = _User(_id('u'), login);
    return _users[user.id] = user;
  }

  void _push(String userId, Json event) {
    for (final ws in [...?_sockets[userId]]) {
      ws.add(jsonEncode(event));
    }
  }

  String _string(Json body, String key) {
    final v = body[key];
    if (v is String && v.isNotEmpty) return v;
    throw _Error(400, 'bad_request', '"$key" is required');
  }

  // ---------------------------------------------------------------- routes

  Future<(int, Object?)> _route(
    HttpRequest req,
    List<String> path,
    Json body,
  ) async {
    final route = '${req.method} ${path.first}';
    if (route == 'POST auth') return _authRoute(path.skip(1).join('/'), body);
    final user = _auth(req);
    switch ((route, path.length)) {
      case ('GET me', 1):
        return (200, _account(user));
      case ('PUT me', 1):
        return (200, _saveMe(user, body));
      case ('DELETE me', 1):
        _users.remove(user.id);
        _conversations.removeWhere((_, c) => c.userId == user.id);
        _access.removeWhere((_, id) => id == user.id);
        _refresh.removeWhere((_, id) => id == user.id);
        return (204, null);
      case ('GET discover', 1):
        return (200, {'profiles': _discover(user, req.uri.queryParameters)});
      case ('POST swipes', 1):
        return (200, _swipe(user, body));
      case ('GET likes', 1):
        return (
          200,
          {
            'profiles': [
              for (final b in _bots.values)
                if (b.likesYou && !user.swiped.contains(b.id)) profileToJson(b),
            ],
          },
        );
      case ('GET profiles', 2):
        final bot = _bots[path[1]];
        final other = _users[path[1]]?.profile;
        if (bot == null && other == null) {
          throw const _Error(404, 'profile_not_found', 'No such profile');
        }
        return (200, bot == null ? other : profileToJson(bot));
      case ('GET conversations', 1):
        final mine =
            _conversations.values.where((c) => c.userId == user.id).toList()
              ..sort((a, b) => _activity(b).compareTo(_activity(a)));
        return (200, {'conversations': mine.map(_conversationJson).toList()});
      case ('DELETE conversations', 2):
        _conversations.remove(_conversation(user, path[1]).id);
        return (204, null);
      case ('GET conversations', 3) when path[2] == 'messages':
        final c = _conversation(user, path[1]);
        final q = req.uri.queryParameters;
        final before = c.messages.indexWhere((m) => m['id'] == q['before']);
        final end = before < 0 ? c.messages.length : before;
        final limit = min(int.tryParse(q['limit'] ?? '') ?? 50, 100);
        return (
          200,
          {'messages': c.messages.sublist(max(0, end - limit), end)},
        );
      case ('POST conversations', 3) when path[2] == 'messages':
        return (201, _send(user, _conversation(user, path[1]), body));
      case ('POST conversations', 3) when path[2] == 'read':
        final c = _conversation(user, path[1]);
        c.unread = 0;
        for (final m in c.messages) {
          if (m['senderId'] != user.id) m['status'] = 'read';
        }
        return (204, null);
      case ('POST reports', 1):
        _string(body, 'profileId');
        const reasons = {
          'fake_profile',
          'inappropriate',
          'harassment',
          'underage',
          'scam',
          'other',
        };
        if (!reasons.contains(body['reason'])) {
          throw const _Error(400, 'bad_request', 'Unknown reason');
        }
        return (204, null);
      case ('POST blocks', 1):
        final id = _string(body, 'profileId');
        user.blocked.add(id);
        _conversations.removeWhere(
          (_, c) => c.userId == user.id && c.bot.id == id,
        );
        return (204, null);
    }
    throw const _Error(404, 'not_found', 'Unknown route');
  }

  (int, Object?) _authRoute(String route, Json body) {
    switch (route) {
      case 'otp/request':
        _string(body, 'phone');
        return (204, null);
      case 'otp/verify':
        final phone = _string(body, 'phone');
        if (body['code'] != kOtp) {
          throw const _Error(401, 'invalid_code', 'Wrong or expired code');
        }
        return (200, _session(_login(phone)));
      case 'google':
        // Any ID token stands for a distinct Google account here.
        return (200, _session(_login('google:${_string(body, 'idToken')}')));
      case 'refresh':
        final userId = _refresh.remove(body['refreshToken']);
        final user = _users[userId];
        if (user == null) {
          throw const _Error(401, 'invalid_refresh_token', 'Sign in again');
        }
        return (200, _session(user));
      case 'logout':
        _refresh.remove(body['refreshToken']);
        return (204, null);
    }
    throw const _Error(404, 'not_found', 'Unknown route');
  }

  Json _account(_User user) {
    final profile = user.profile;
    if (profile == null) {
      throw const _Error(404, 'profile_not_found', 'Finish profile setup');
    }
    return {
      'profile': profile,
      'preferences': user.preferences,
      'premium': false,
      'phone': user.login.startsWith('google:') ? '' : user.login,
    };
  }

  Json _saveMe(_User user, Json body) {
    final input = body['profile'];
    final prefs = body['preferences'];
    if (input is! Json || prefs is! Json) {
      throw const _Error(400, 'bad_request', 'profile and preferences');
    }
    final birthday = DateTime.tryParse('${input['birthday']}') ?? user.birthday;
    if (birthday == null) {
      throw const _Error(422, 'validation_failed', 'birthday is required');
    }
    final now = DateTime.now();
    var age = now.year - birthday.year;
    if (now.month < birthday.month ||
        (now.month == birthday.month && now.day < birthday.day)) {
      age--;
    }
    if (age < 18) throw const _Error(422, 'validation_failed', 'Must be 18+');
    if ((input['photos'] as List?) == null ||
        (input['photos']! as List).length < 2) {
      throw const _Error(422, 'validation_failed', 'At least 2 photos');
    }
    final profile = {...input, 'id': user.id, 'age': age, 'distanceKm': 0}
      ..remove('birthday');
    profileFromJson(profile); // validates the shape (name, gender, ...)
    preferencesFromJson(prefs);
    user
      ..birthday = birthday
      ..profile = profile
      ..preferences = prefs;
    return _account(user);
  }

  List<Json> _discover(_User user, Map<String, String> q) {
    final p = preferencesFromJson({
      if (q['interestedIn'] case final g?) 'interestedIn': g.split(','),
      if (q['minAge'] case final v?) 'minAge': int.parse(v),
      if (q['maxAge'] case final v?) 'maxAge': int.parse(v),
      if (q['maxDistanceKm'] case final v?) 'maxDistanceKm': int.parse(v),
      'verifiedOnly': q['verifiedOnly'] == 'true',
    });
    final matched = {
      for (final c in _conversations.values)
        if (c.userId == user.id) c.bot.id,
    };
    return [
      for (final b in _bots.values)
        if (!user.swiped.contains(b.id) &&
            !user.blocked.contains(b.id) &&
            !matched.contains(b.id) &&
            (q['interestedIn'] == null || p.interestedIn.contains(b.gender)) &&
            b.age >= p.minAge &&
            b.age <= p.maxAge &&
            b.distanceKm <= p.maxDistanceKm &&
            (!p.verifiedOnly || b.verified))
          profileToJson(b),
    ];
  }

  Json _swipe(_User user, Json body) {
    final bot = _bots[_string(body, 'profileId')];
    if (bot == null) {
      throw const _Error(404, 'profile_not_found', 'No such profile');
    }
    final action = _string(body, 'action');
    if (!const {'pass', 'like', 'super_like'}.contains(action)) {
      throw const _Error(400, 'bad_request', 'Unknown action');
    }
    if (action == 'super_like') {
      // Premium is a client-side demo toggle, so the server treats everyone as free.
      if (user.superLikes >= 1) {
        throw const _Error(429, 'super_like_limit', 'One Super Like a day');
      }
      user.superLikes++;
    }
    user.swiped.add(bot.id);
    if (action == 'pass') return {'matched': false};
    if (bot.likesYou) {
      return {
        'matched': true,
        'conversation': _conversationJson(_match(user, bot)),
      };
    }
    if (bot.verified) {
      // Likes back a moment later: arrives over the socket as match.created.
      unawaited(
        Future<void>.delayed(botDelay * 2, () {
          if (!_users.containsKey(user.id)) return; // account deleted
          if (user.blocked.contains(bot.id)) return;
          _push(user.id, {
            'type': 'match.created',
            'conversation': _conversationJson(_match(user, bot)),
          });
        }),
      );
    }
    return {'matched': false};
  }

  _Conversation _match(_User user, Profile bot) {
    final c = _Conversation(_id('c'), user.id, bot);
    return _conversations[c.id] = c;
  }

  _Conversation _conversation(_User user, String id) {
    final c = _conversations[id];
    if (c == null || c.userId != user.id) {
      throw const _Error(404, 'conversation_not_found', 'Unmatched or blocked');
    }
    return c;
  }

  DateTime _activity(_Conversation c) => c.messages.isEmpty
      ? c.matchedAt
      : DateTime.parse(c.messages.last['sentAt']! as String);

  Json _conversationJson(_Conversation c) => {
    'id': c.id,
    'other': profileToJson(c.bot),
    'matchedAt': dateToJson(c.matchedAt),
    'unread': c.unread,
    'messages': c.messages.sublist(max(0, c.messages.length - 50)),
  };

  Json _send(_User user, _Conversation c, Json body) {
    final clientId = _string(body, 'clientId');
    final existing = c.messages.where((m) => m['clientId'] == clientId);
    if (existing.isNotEmpty) return existing.first;
    final kind = _string(body, 'kind');
    if (!const {'text', 'image', 'voice'}.contains(kind)) {
      throw const _Error(400, 'bad_request', 'Unknown kind');
    }
    final text = body['text'] as String? ?? '';
    if (kind == 'text' && text.trim().isEmpty) {
      throw const _Error(422, 'validation_failed', 'Empty message');
    }
    final message = {
      'id': _id('m'),
      'clientId': clientId,
      'conversationId': c.id,
      'senderId': user.id,
      'kind': kind,
      'text': text,
      'imageSeed': body['imageSeed'],
      'voiceSeconds': body['voiceSeconds'],
      'sentAt': dateToJson(DateTime.now()),
      'status': 'sent',
    };
    c.messages.add(message);
    unawaited(_botAnswer(c));
    return message;
  }

  /// The bot reads, types, answers.
  Future<void> _botAnswer(_Conversation c) async {
    bool gone() => !_conversations.containsKey(c.id);
    await Future<void>.delayed(botDelay ~/ 2);
    if (gone()) return;
    for (final m in c.messages) {
      if (m['senderId'] == c.userId) m['status'] = 'read';
    }
    _push(c.userId, {'type': 'conversation.read', 'conversationId': c.id});
    _push(c.userId, {'type': 'typing', 'conversationId': c.id, 'typing': true});
    await Future<void>.delayed(botDelay);
    if (gone()) return;
    final reply = {
      'id': _id('m'),
      'conversationId': c.id,
      'senderId': c.bot.id,
      'kind': 'text',
      'text': _replies[c.messages.length % _replies.length],
      'sentAt': dateToJson(DateTime.now()),
      'status': 'sent',
    };
    c
      ..messages.add(reply)
      ..unread += 1;
    _push(c.userId, {
      'type': 'message.created',
      'conversationId': c.id,
      'message': reply,
    });
    _push(c.userId, {
      'type': 'typing',
      'conversationId': c.id,
      'typing': false,
    });
  }
}

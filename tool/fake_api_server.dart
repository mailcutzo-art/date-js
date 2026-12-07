// A local stand-in for the Melt backend: the REST routes of `api/openapi.yaml` and the
// realtime socket of `api/README.md`, in memory. The demo profiles are bots: the ones who
// "like you" match at once, verified ones like back a moment later, and every bot reads,
// types and answers messages (and shares its desires back once the user shares theirs).
// Real users who finished setup also see each other, and two mutual likes make a match.
// Every request runs through the same guardrails as the demo app (`Guardrails`): device
// checks, OTP and sign-in limits, spam and swipe limits, daily location updates and
// report-based restriction. View-once media is handed out once, through its `open` route.
//
//   dart run tool/fake_api_server.dart [port]     (default 8080; OTP is 123456)
//
// The command line server lets emulators in (for development); tests and FakeApiServer.start
// refuse them, like production.
//
// Pure Dart (dart:io), no Flutter: tests start it in-process with FakeApiServer.start().
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:date_js/data/api/api_json.dart';
import 'package:date_js/data/mock/mock_profiles.dart';
import 'package:date_js/domain/models/desires.dart';
import 'package:date_js/domain/models/geo.dart';
import 'package:date_js/domain/models/preferences.dart';
import 'package:date_js/domain/security/guardrails.dart';

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8080 : int.parse(args.first);
  final server = await FakeApiServer.start(
    port: port,
    address: InternetAddress.anyIPv4,
    allowEmulators: true,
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

  /// Encrypted at rest and kept out of analytics on a real server.
  Json desires = desiresToJson(const Desires());
  final swiped = <String>{};
  final liked = <String>{};
  final blocked = <String>{};
  int superLikes = 0;

  /// Named after the last shared location; null until the user shares one.
  String? city;
}

/// A match between two members: a user and a bot, or two users.
class _Conversation {
  _Conversation(this.id, this.a, this.b);
  final String id;
  final String a;
  final String b;
  final matchedAt = DateTime.now();
  final messages = <Json>[];
  final unread = <String, int>{};

  /// Desire groups each member shared with the other from the chat.
  final shared = <String, Set<String>>{};

  bool has(String member) => a == member || b == member;
  String other(String member) => a == member ? b : a;
}

class FakeApiServer {
  FakeApiServer._(
    this._server,
    this.botDelay,
    this.guard,
    this._clock, {
    required this.allowEmulators,
  });

  /// [clock] drives every limit (tests move it forward); [allowEmulators] is for local
  /// development only.
  static Future<FakeApiServer> start({
    int port = 0,
    Object? address,
    Duration botDelay = const Duration(milliseconds: 1200),
    GuardrailLimits limits = const GuardrailLimits(),
    DateTime Function()? clock,
    bool allowEmulators = false,
  }) async {
    final server = await HttpServer.bind(
      address ?? InternetAddress.loopbackIPv4,
      port,
    );
    final now = clock ?? DateTime.now;
    final api = FakeApiServer._(
      server,
      botDelay,
      Guardrails(limits: limits, clock: now),
      now,
      allowEmulators: allowEmulators,
    );
    server.listen(api._handle);
    return api;
  }

  final HttpServer _server;

  /// How long bots take to read, then to answer.
  final Duration botDelay;

  /// The anti-abuse rules and their counters.
  final Guardrails guard;
  final DateTime Function() _clock;
  final bool allowEmulators;

  /// Screenshot and recording reports (`POST /security/events`), oldest first.
  final List<({String userId, String type})> securityEvents = [];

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
      final deviceId = req.headers.value('x-device-id');
      guard.checkDevice(
        deviceId,
        DeviceFlag.decode(req.headers.value('x-device-integrity')),
        allowEmulators: allowEmulators,
      );
      if (path.join('/') == 'realtime') {
        final user = _auth(req);
        final ws = await WebSocketTransformer.upgrade(req);
        final sockets = _sockets.putIfAbsent(user.id, () => {})..add(ws);
        ws.listen(
          (frame) => _onClientFrame(user, frame),
          onDone: () => sockets.remove(ws),
        );
        return;
      }
      final text = await utf8.decoder.bind(req).join();
      final body = text.isEmpty ? const <String, Object?>{} : jsonDecode(text);
      if (body is! Json) throw const _Error(400, 'bad_request', 'JSON object');
      final (status, json) = await _route(req, path, body, deviceId!);
      res.statusCode = status;
      if (json != null) {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode(json));
      }
    } on _Error catch (e) {
      _error(res, e.status, e.code, e.message);
    } on GuardrailViolation catch (e) {
      _error(res, e.status, e.code, e.message, retryAt: e.retryAt);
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

  void _error(
    HttpResponse res,
    int status,
    String code,
    String message, {
    DateTime? retryAt,
  }) {
    res
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode({
          'error': {
            'code': code,
            'message': message,
            if (retryAt != null) 'retryAt': dateToJson(retryAt),
          },
        }),
      );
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
    String deviceId,
  ) async {
    final route = '${req.method} ${path.first}';
    if (route == 'POST auth') {
      return _authRoute(path.skip(1).join('/'), body, deviceId);
    }
    final user = _auth(req);
    switch ((route, path.length)) {
      case ('GET me', 1):
        return (200, _account(user));
      case ('PUT me', 1):
        return (200, _saveMe(user, body));
      case ('DELETE me', 1):
        for (final c in _mine(user)) {
          _remove(c, by: user.id);
        }
        _users.remove(user.id);
        _access.removeWhere((_, id) => id == user.id);
        _refresh.removeWhere((_, id) => id == user.id);
        return (204, null);
      case ('GET me', 2) when path[1] == 'desires':
        return (200, user.desires);
      case ('PUT me', 2) when path[1] == 'desires':
        return (200, _saveDesires(user, body));
      case ('PUT me', 2) when path[1] == 'location':
        return (200, _updateLocation(user, body));
      case ('DELETE me', 2) when path[1] == 'desires':
        user.desires = desiresToJson(const Desires());
        for (final c in _mine(user)) {
          c.shared.remove(user.id);
        }
        return (204, null);
      case ('GET discover', 1):
        return (200, {'profiles': _discover(user, req.uri.queryParameters)});
      case ('POST swipes', 1):
        return (200, _swipe(user, body));
      case ('GET likes', 1):
        final matched = {for (final c in _mine(user)) c.other(user.id)};
        return (
          200,
          {
            'profiles': [
              for (final b in _bots.values)
                if (b.likesYou && !user.swiped.contains(b.id)) profileToJson(b),
              for (final u in _users.values)
                if (u.liked.contains(user.id) &&
                    !user.swiped.contains(u.id) &&
                    !matched.contains(u.id))
                  ?_profileJson(u.id),
            ],
          },
        );
      case ('GET profiles', 2):
        final profile = _profileJson(path[1]);
        if (profile == null) {
          throw const _Error(404, 'profile_not_found', 'No such profile');
        }
        return (200, profile);
      case ('GET conversations', 1):
        final mine = _mine(user)
          ..sort((a, b) => _activity(b).compareTo(_activity(a)));
        return (
          200,
          {
            'conversations': [
              for (final c in mine) _conversationJson(c, user.id),
            ],
          },
        );
      case ('GET conversations', 2):
        final c = _conversation(user, path[1]);
        return (
          200,
          {
            ..._conversationJson(c, user.id),
            'desires': _desiresBetween(c, user.id),
          },
        );
      case ('DELETE conversations', 2):
        _remove(_conversation(user, path[1]), by: user.id);
        return (204, null);
      case ('GET conversations', 3) when path[2] == 'messages':
        final c = _conversation(user, path[1]);
        final q = req.uri.queryParameters;
        final before = c.messages.indexWhere((m) => m['id'] == q['before']);
        final end = before < 0 ? c.messages.length : before;
        final limit = min(int.tryParse(q['limit'] ?? '') ?? 50, 100);
        return (
          200,
          {
            'messages': [
              for (final m in c.messages.sublist(max(0, end - limit), end))
                _public(m),
            ],
          },
        );
      case ('POST conversations', 3) when path[2] == 'messages':
        return (201, _send(user, _conversation(user, path[1]), body));
      case ('POST conversations', 5)
          when path[2] == 'messages' && path[4] == 'open':
        return (200, _open(user, _conversation(user, path[1]), path[3]));
      case ('POST conversations', 3) when path[2] == 'read':
        final c = _conversation(user, path[1]);
        _read(c, reader: user.id);
        return (204, null);
      case ('PUT conversations', 3) when path[2] == 'desires':
        return (200, _share(user, _conversation(user, path[1]), body));
      case ('POST security', 2) when path[1] == 'events':
        final type = body['type'];
        if (type != 'screenshot' && type != 'screen_recording') {
          throw const _Error(400, 'bad_request', 'Unknown event type');
        }
        securityEvents.add((userId: user.id, type: type! as String));
        return (204, null);
      case ('POST reports', 1):
        final reported = _string(body, 'profileId');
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
        guard.report(user.id, reported);
        return (204, null);
      case ('POST blocks', 1):
        final id = _string(body, 'profileId');
        user.blocked.add(id);
        for (final c in _mine(user)) {
          if (c.other(user.id) == id) _remove(c, by: user.id);
        }
        return (204, null);
    }
    throw const _Error(404, 'not_found', 'Unknown route');
  }

  /// E.164: a plus, a country code and the number, 8 to 15 digits in all.
  static final _phone = RegExp(r'^\+[1-9]\d{7,14}$');

  String _phoneOf(Json body) {
    final phone = _string(body, 'phone');
    if (!_phone.hasMatch(phone)) {
      throw const _Error(422, 'invalid_phone', 'Use the +country format');
    }
    return phone;
  }

  /// A new session for [user] on [deviceId], if the device ledger allows it.
  Json _signIn(_User user, String deviceId) {
    guard.signIn(deviceId, user.id);
    return _session(user);
  }

  (int, Object?) _authRoute(String route, Json body, String deviceId) {
    switch (route) {
      case 'otp/request':
        guard.otpRequest(_phoneOf(body), deviceId);
        return (204, null);
      case 'otp/verify':
        final phone = _phoneOf(body);
        guard.otpAttempt(phone);
        final correct = body['code'] == kOtp;
        guard.otpResult(phone, correct: correct);
        if (!correct) {
          throw const _Error(401, 'invalid_code', 'Wrong or expired code');
        }
        return (200, _signIn(_login(phone), deviceId));
      case 'google':
        // Any ID token stands for a distinct Google account here.
        final user = _login('google:${_string(body, 'idToken')}');
        return (200, _signIn(user, deviceId));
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
      'location': _locationJson(user),
    };
  }

  Json? _locationJson(_User user) {
    final fix = guard.lastLocation(user.id);
    final city = user.city;
    if (fix == null || city == null) return null;
    return locationStatusToJson(
      LocationStatus(
        city: city,
        updatedAt: fix.at,
        nextUpdateAt: guard.nextLocationUpdate(user.id)!,
      ),
    );
  }

  /// One GPS fix a day; never a mocked one or one too far from the last. Only the nearest
  /// city is kept on the profile, and coordinates are rounded to about 1 km.
  Json _updateLocation(_User user, Json body) {
    final lat = body['latitude'];
    final lon = body['longitude'];
    if (lat is! num || lon is! num) {
      throw const _Error(400, 'bad_request', 'latitude and longitude');
    }
    final fix = guard.location(
      user.id,
      GeoPoint(lat.toDouble(), lon.toDouble()),
      mocked: body['mocked'] == true,
    );
    user.city = nearestCity(fix.point);
    user.profile?['city'] = user.city;
    return _locationJson(user)!;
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
    final city = user.city;
    if (city == null) {
      throw const _Error(422, 'location_required', 'Share your location first');
    }
    if ((input['photos'] as List?) == null ||
        (input['photos']! as List).length < 2) {
      throw const _Error(422, 'validation_failed', 'At least 2 photos');
    }
    if (((input['interests'] as List?)?.length ?? 0) > 10) {
      throw const _Error(422, 'validation_failed', 'At most 10 interests');
    }
    if ((input['bio'] as String? ?? '').length > 300) {
      throw const _Error(422, 'validation_failed', 'Bio is 300 characters max');
    }
    // The city is never typed in: it comes from the shared location.
    final profile = {
      ...input,
      'id': user.id,
      'age': age,
      'city': city,
      'distanceKm': 0,
    }..remove('birthday');
    profileFromJson(profile); // validates the shape (name, gender, ...)
    preferencesFromJson(prefs);
    user
      ..birthday = birthday
      ..profile = profile
      ..preferences = prefs;
    return _account(user);
  }

  List<_Conversation> _mine(_User user) => [
    for (final c in _conversations.values)
      if (c.has(user.id)) c,
  ];

  bool _isBot(String id) => _bots.containsKey(id);

  /// Someone's public profile: a bot, or a user who finished setup.
  Json? _profileJson(String id) {
    final bot = _bots[id];
    if (bot != null) return profileToJson(bot);
    return _users[id]?.profile;
  }

  /// Users that [user] may see in discovery (finished setup, no block either way).
  Iterable<_User> _people(_User user) => _users.values.where(
    (u) => u.id != user.id && u.profile != null && !u.blocked.contains(user.id),
  );

  List<Json> _discover(_User user, Map<String, String> q) {
    final p = preferencesFromJson({
      if (q['interestedIn'] case final g?) 'interestedIn': g.split(','),
      if (q['minAge'] case final v?) 'minAge': int.parse(v),
      if (q['maxAge'] case final v?) 'maxAge': int.parse(v),
      if (q['maxDistanceKm'] case final v?) 'maxDistanceKm': int.parse(v),
      'verifiedOnly': q['verifiedOnly'] == 'true',
      if (q['lookingFor'] case final l? when l.isNotEmpty)
        'lookingFor': l.split(','),
    });
    final matched = {for (final c in _mine(user)) c.other(user.id)};
    final candidates = [
      ..._bots.values,
      for (final u in _people(user)) profileFromJson(u.profile!),
    ];
    return [
      for (final b in candidates)
        if (!user.swiped.contains(b.id) &&
            !user.blocked.contains(b.id) &&
            !guard.isRestricted(b.id) &&
            !matched.contains(b.id) &&
            (q['interestedIn'] == null || p.interestedIn.contains(b.gender)) &&
            b.age >= p.minAge &&
            b.age <= p.maxAge &&
            b.distanceKm <= p.maxDistanceKm &&
            (!p.verifiedOnly || b.verified) &&
            (p.lookingFor.isEmpty || p.lookingFor.contains(b.lookingFor)))
          ?_profileJson(b.id),
    ];
  }

  Json _swipe(_User user, Json body) {
    final id = _string(body, 'profileId');
    final bot = _bots[id];
    final other = _users[id];
    if (bot == null && (other == null || other.profile == null)) {
      throw const _Error(404, 'profile_not_found', 'No such profile');
    }
    final action = _string(body, 'action');
    if (!const {'pass', 'like', 'super_like'}.contains(action)) {
      throw const _Error(400, 'bad_request', 'Unknown action');
    }
    // Premium is a client-side demo toggle, so the server treats everyone as free.
    if (action == 'super_like' && user.superLikes >= 1) {
      throw const _Error(429, 'super_like_limit', 'One Super Like a day');
    }
    guard.swipe(user.id, like: action != 'pass');
    if (action == 'super_like') user.superLikes++;
    user.swiped.add(id);
    if (action == 'pass') return {'matched': false};
    user.liked.add(id);
    if (other != null) {
      if (!other.liked.contains(user.id)) return {'matched': false};
      final c = _match(user.id, other.id);
      _push(other.id, {
        'type': 'match.created',
        'conversation': _conversationJson(c, other.id),
      });
      return {'matched': true, 'conversation': _conversationJson(c, user.id)};
    }
    if (bot!.likesYou) {
      return {
        'matched': true,
        'conversation': _conversationJson(_match(user.id, bot.id), user.id),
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
            'conversation': _conversationJson(_match(user.id, bot.id), user.id),
          });
        }),
      );
    }
    return {'matched': false};
  }

  _Conversation _match(String a, String b) {
    final c = _Conversation(_id('c'), a, b);
    return _conversations[c.id] = c;
  }

  _Conversation _conversation(_User user, String id) {
    final c = _conversations[id];
    if (c == null || !c.has(user.id)) {
      throw const _Error(404, 'conversation_not_found', 'Unmatched or blocked');
    }
    return c;
  }

  /// Unmatch or block: gone for both, and the other user hears about it.
  void _remove(_Conversation c, {required String by}) {
    _conversations.remove(c.id);
    final other = c.other(by);
    if (!_isBot(other)) {
      _push(other, {'type': 'conversation.removed', 'conversationId': c.id});
    }
  }

  void _read(_Conversation c, {required String reader}) {
    c.unread[reader] = 0;
    for (final m in c.messages) {
      if (m['senderId'] != reader) m['status'] = 'read';
    }
    final other = c.other(reader);
    if (!_isBot(other)) {
      _push(other, {'type': 'conversation.read', 'conversationId': c.id});
    }
  }

  DateTime _activity(_Conversation c) => c.messages.isEmpty
      ? c.matchedAt
      : DateTime.parse(c.messages.last['sentAt']! as String);

  Json _conversationJson(_Conversation c, String viewer) => {
    'id': c.id,
    'other': _profileJson(c.other(viewer)),
    'matchedAt': dateToJson(c.matchedAt),
    'unread': c.unread[viewer] ?? 0,
    'messages': [
      for (final m in c.messages.sublist(max(0, c.messages.length - 50)))
        _public(m),
    ],
  };

  /// A message as clients see it: view-once media never carries its seed (only `open`
  /// hands it out, once).
  Json _public(Json m) =>
      m['viewOnce'] == true ? ({...m}..remove('imageSeed')) : m;

  Json _message(_Conversation c, String sender, Json fields) {
    final message = {
      'id': _id('m'),
      'conversationId': c.id,
      'senderId': sender,
      'sentAt': dateToJson(DateTime.now()),
      'status': 'sent',
      ...fields,
    };
    c.messages.add(message);
    final other = c.other(sender);
    c.unread[other] = (c.unread[other] ?? 0) + 1;
    if (!_isBot(other)) {
      _push(other, {
        'type': 'message.created',
        'conversationId': c.id,
        'message': _public(message),
      });
    }
    return message;
  }

  Json _send(_User user, _Conversation c, Json body) {
    final clientId = _string(body, 'clientId');
    final existing = c.messages.where((m) => m['clientId'] == clientId);
    if (existing.isNotEmpty) return _public(existing.first);
    final kind = _string(body, 'kind');
    if (!const {'text', 'image', 'voice', 'video'}.contains(kind)) {
      throw const _Error(400, 'bad_request', 'Unknown kind');
    }
    final text = body['text'] as String? ?? '';
    if (kind == 'text' && text.trim().isEmpty) {
      throw const _Error(422, 'validation_failed', 'Empty message');
    }
    if (text.length > 2000) {
      throw const _Error(422, 'validation_failed', '2000 characters max');
    }
    final media = kind == 'image' || kind == 'video';
    if (media && body['imageSeed'] is! num) {
      throw const _Error(422, 'validation_failed', 'imageSeed is required');
    }
    final seconds = body['videoSeconds'];
    if (kind == 'video' && (seconds is! num || seconds <= 0 || seconds > 60)) {
      throw const _Error(422, 'validation_failed', 'Videos are 1 to 60 s');
    }
    guard.message(user.id, c.id, text);
    final message = _message(c, user.id, {
      'clientId': clientId,
      'kind': kind,
      'text': text,
      'imageSeed': body['imageSeed'],
      'voiceSeconds': body['voiceSeconds'],
      if (kind == 'video') 'videoSeconds': seconds,
      // View once unless the sender turned it off.
      if (media) 'viewOnce': body['viewOnce'] != false,
    });
    final other = c.other(user.id);
    if (_isBot(other)) unawaited(_botAnswer(c, user.id, other));
    return _public(message);
  }

  /// Hands a view-once photo or video to its receiver, once, then forgets the media.
  Json _open(_User user, _Conversation c, String messageId) {
    final m = c.messages.firstWhere(
      (m) => m['id'] == messageId,
      orElse: () => throw const _Error(404, 'message_not_found', 'No message'),
    );
    if (m['viewOnce'] != true) {
      throw const _Error(400, 'bad_request', 'Not a view-once message');
    }
    if (m['senderId'] == user.id) {
      throw const _Error(403, 'not_recipient', 'Only the receiver opens it');
    }
    if (m['openedAt'] != null) {
      throw const _Error(410, 'already_opened', 'Already opened');
    }
    final media = {
      'kind': m['kind'],
      'seed': m['imageSeed'],
      'videoSeconds': ?m['videoSeconds'],
      'openedAt': _opened(c, m),
    };
    return media;
  }

  /// Marks [m] opened, drops its media for good and tells the sender. Returns the time.
  String _opened(_Conversation c, Json m) {
    final at = dateToJson(_clock());
    m
      ..['openedAt'] = at
      ..remove('imageSeed');
    final sender = m['senderId']! as String;
    if (!_isBot(sender)) {
      _push(sender, {
        'type': 'message.opened',
        'conversationId': c.id,
        'messageId': m['id'],
        'openedAt': at,
      });
    }
    return at;
  }

  /// The bot reads, types, answers.
  Future<void> _botAnswer(_Conversation c, String userId, String bot) async {
    bool gone() => !_conversations.containsKey(c.id);
    await Future<void>.delayed(botDelay ~/ 2);
    if (gone()) return;
    for (final m in c.messages) {
      if (m['senderId'] == userId) m['status'] = 'read';
    }
    _push(userId, {'type': 'conversation.read', 'conversationId': c.id});
    // Bots open view-once media as soon as they read it.
    for (final m in [...c.messages]) {
      if (m['senderId'] == userId &&
          m['viewOnce'] == true &&
          m['openedAt'] == null) {
        _opened(c, m);
      }
    }
    _push(userId, {'type': 'typing', 'conversationId': c.id, 'typing': true});
    await Future<void>.delayed(botDelay);
    if (gone()) return;
    _message(c, bot, {
      'kind': 'text',
      'text': _replies[c.messages.length % _replies.length],
    });
    _push(userId, {'type': 'typing', 'conversationId': c.id, 'typing': false});
  }

  // ---------------------------------------------------------------- desires

  Json _saveDesires(_User user, Json body) {
    final tags = body['tags'];
    if (tags is! List || tags.any((t) => !kAllDesireTags.contains(t))) {
      throw const _Error(422, 'validation_failed', 'Curated tags only');
    }
    if (tags.length > kMaxDesires) {
      throw const _Error(422, 'validation_failed', 'At most 10 desires');
    }
    const visibilities = {'only_me', 'matches', 'chosen'};
    if (!visibilities.contains(body['visibility'])) {
      throw const _Error(400, 'bad_request', 'Unknown visibility');
    }
    user.desires = desiresToJson(desiresFromJson(body));
    return user.desires;
  }

  /// The tags of [member] that the other side of [c] may see, or null when none.
  List<String>? _visibleDesires(_Conversation c, String member) {
    final shared = c.shared[member] ?? const <String>{};
    if (_isBot(member)) {
      return shared.isEmpty ? null : kDemoDesires[member];
    }
    final user = _users[member];
    if (user == null) return null;
    final desires = desiresFromJson(user.desires);
    final visible = switch (desires.visibility) {
      DesireVisibility.onlyMe => const <String>{},
      DesireVisibility.matches => desires.tags,
      DesireVisibility.chosen => desires.tagsIn(shared),
    };
    return visible.isEmpty ? null : [...visible];
  }

  /// `ConversationDesires` for [viewer]: never more than the other member granted.
  Json _desiresBetween(_Conversation c, String viewer) => sharedDesiresToJson(
    SharedDesires(
      theirs: _visibleDesires(c, c.other(viewer)),
      mySharedGroups: c.shared[viewer] ?? const {},
    ),
  );

  Json _share(_User user, _Conversation c, Json body) {
    final groups = body['groups'];
    final known = {for (final g in kDesireGroups) g.id};
    if (groups is! List || groups.any((g) => !known.contains(g))) {
      throw const _Error(400, 'bad_request', 'Unknown desire group');
    }
    final before = c.shared[user.id] ?? const <String>{};
    final next = {...groups.cast<String>()};
    c.shared[user.id] = next;
    Json? message;
    if (next.difference(before).isNotEmpty) {
      message = _message(c, user.id, {'kind': 'desires_shared', 'text': ''});
      final other = c.other(user.id);
      if (_isBot(other)) unawaited(_botShares(c, user.id, other));
    }
    return {'desires': _desiresBetween(c, user.id), 'message': message};
  }

  /// A bot with desires shares all of them back once.
  Future<void> _botShares(_Conversation c, String userId, String bot) async {
    final tags = kDemoDesires[bot];
    if (tags == null || (c.shared[bot]?.isNotEmpty ?? false)) return;
    await Future<void>.delayed(botDelay);
    if (!_conversations.containsKey(c.id)) return;
    c.shared[bot] = {for (final t in tags) ?desireGroupOf(t)?.id};
    _message(c, bot, {'kind': 'desires_shared', 'text': ''});
  }

  // ---------------------------------------------------------------- realtime

  /// Every client frame received (tests read it).
  final List<Json> clientFrames = [];

  void _onClientFrame(_User user, Object? raw) {
    if (raw is! String) return;
    final Object? frame;
    try {
      frame = jsonDecode(raw);
    } on FormatException {
      return;
    }
    if (frame is! Json) return;
    clientFrames.add(frame);
    if (frame['type'] != 'typing') return;
    final c = _conversations[frame['conversationId']];
    if (c == null || !c.has(user.id)) return;
    final other = c.other(user.id);
    if (_isBot(other)) return;
    _push(other, {
      'type': 'typing',
      'conversationId': c.id,
      'typing': frame['typing'] == true,
    });
  }
}

# Melt API

The contract between the app and its backend. No production server exists yet: this folder is
the spec to build it against, and `tool/fake_api_server.dart` is an in-memory stand-in that
implements it so the app runs end to end today.

- REST: [`openapi.yaml`](openapi.yaml) (auth, profile, discovery, swipes, chat, safety).
- Realtime: one WebSocket per signed-in app, described below.

## Run the app against the fake server

```
dart run tool/fake_api_server.dart            # http://localhost:8080/v1, OTP 123456
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/v1     # Android emulator
flutter run --dart-define=API_BASE_URL=http://localhost:8080/v1    # desktop / iOS simulator
```

Without `API_BASE_URL` the app uses its built-in demo data (`lib/data/mock/`), as before.
On a phone, use the computer's LAN address. Debug Android builds allow plain `http`
(`android/app/src/debug/AndroidManifest.xml`); release builds need `https`.

The command-line server lets emulators in (`allowEmulators`) so the app can be developed on
one; tests and production refuse them. It enforces the same guardrails as the demo app
(`lib/domain/security/guardrails.dart`), so limits, cooldowns and view-once behave the same.

The fake server keeps everything in memory (a restart wipes it). The demo profiles are bots:
the ones who "like you" match at once, verified ones like back after a few seconds (a live
`match.created`), and every bot reads, types and answers messages.

## Auth

`POST /auth/otp/verify` (or `/auth/google`) returns an access and a refresh token. Send
`Authorization: Bearer <accessToken>` on every other call. On `401 token_expired`, call
`/auth/refresh` once (refresh tokens rotate: keep the new one) and retry. The app keeps the
tokens in the Keychain / Keystore (`SecureTokenStore`) and restores them on launch.

## Device headers

Every request, the WebSocket upgrade included, carries `X-Device-Id` (a random id per install,
kept in the Keychain / Keystore, never a hardware id) and `X-Device-Integrity` (what the app
detected: `emulator`, `compromised`, `debugger`, `hooked`, comma-separated). The server
refuses flagged devices and pauses devices with too many accounts or sign-ins
(`device_suspicious`). See the guardrail list at the top of `openapi.yaml` and
[`docs/security.md`](../docs/security.md).

## Realtime: `GET /v1/realtime` (WebSocket)

Connect with the same `Authorization: Bearer` and device headers. The server refuses the upgrade with
`401` when the token is missing or expired: refresh, then reconnect. Clients reconnect with
backoff (1 s doubling to 30 s) and reload `GET /conversations` after a reconnect, since events
are not replayed.

Every frame is a JSON text message with a `type`. Server to client:

| `type` | Fields | Meaning |
|---|---|---|
| `message.created` | `conversationId`, `message` (`Message`) | The other person sent a message. Not echoed to its sender. |
| `typing` | `conversationId`, `typing` (bool) | The other person started or stopped typing. |
| `conversation.read` | `conversationId` | The other person read everything the user sent there. |
| `match.created` | `conversation` (`Conversation`) | A new match made by the other side (someone liked back later). A match made by the user's own swipe comes in the `POST /swipes` response instead. |
| `conversation.removed` | `conversationId` | Unmatched or blocked by the other person. |
| `message.opened` | `conversationId`, `messageId`, `openedAt` | The receiver opened a view-once photo or video the user sent. |

Client to server:

| `type` | Fields |
|---|---|
| `typing` | `conversationId`, `typing` (bool) |

The app sends `typing: true` at most once every 3 s while the user keeps typing (a keep-alive),
and `typing: false` when the draft is cleared, sent, or the chat is closed. The server relays it
to the other member as the `typing` event above.

Clients ignore types they do not know, so new events can ship without breaking old apps.

## Not covered yet

Photo upload (`POST /me/photos` is specified; the app still uses generated artwork seeds),
Google ID tokens (the app needs the Google Sign-In SDK), billing (Premium is a local demo
toggle the server does not know about) and push notifications.

## Desires

Desires are sensitive: they live only behind `/me/desires` and `/conversations/{id}/desires`,
never in `GET /discover` or a public profile. Visibility `only_me` shows nothing to anyone,
`matches` shows every tag to every match, and `chosen` shows only the groups the user shared in
that chat. "In common" is computed only when both people have shared. `DELETE /me/desires` wipes
the tags and every grant. See `openapi.yaml` for the shapes.

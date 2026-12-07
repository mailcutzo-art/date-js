# Security and safety guardrails

What Melt does to keep members safe, where each piece lives, and what still needs a real
backend or a device build to finish.

## Screen capture

| | Android | iOS |
|---|---|---|
| Screenshots | Blocked: `FLAG_SECURE` on the only activity, set before the first frame (`MainActivity.kt`). They come out black. | iOS cannot block them. Every window is drawn inside a secure text field's layer, which the system leaves out of captures (`AppDelegate.swift`, `MeltSecurity.secure`). The screenshot is still reported. |
| Screen recording, mirroring | Blocked by `FLAG_SECURE`. | Same secure layer, plus a blur cover while `UIScreen.isCaptured`, and the Flutter `CaptureShield`. |
| App switcher preview | Blank (`FLAG_SECURE`). | Blur cover on resign-active. |
| Overlays from other apps (tapjacking) | Hidden (`setHideOverlayWindows`, Android 12+). | n/a |
| Reporting | Screenshot attempts (Android 14+) and recording state (Android 15+) go to Dart. | Screenshots and capture changes go to Dart. |

Dart side: `SecurityGate` (`lib/app/shell/security_gate.dart`) shows "Screenshots aren't
allowed", hides the app while recording, and reports each attempt with
`POST /security/events` so repeat offenders can be reviewed.

The iOS secure-layer technique is widely used but relies on UIKit internals: check it on each
new iOS major version (screenshots of the app should come out blank).

## Device integrity

The native side reports four flags (`lib/core/security/device_security.dart`):

- `emulator`: emulator / simulator build properties and files.
- `compromised`: root (su, Magisk, test-keys) or jailbreak (Cydia/Sileo files, sandbox write).
- `debugger`: a debugger attached, or a debuggable (repackaged) Android build.
- `hooked`: Frida, Xposed/LSPosed, Substrate and similar loaded in the process.

`DevicePolicy`: release builds refuse every flag and show `DeviceBlockedScreen` instead of the
app. Debug and profile builds let developers work on emulators; build with
`--dart-define=STRICT_DEVICE=true` to try the release behaviour. The flags also travel to the
API (`X-Device-Integrity`), which refuses the device on its own (`403 device_not_allowed`).

On-device checks can be bypassed by a determined attacker. Before launch, add Play Integrity
(Android) and App Attest (iOS) tokens and verify them on the server.

## Anti-abuse rules

One rule set, `lib/domain/security/guardrails.dart`, used by the local API server
(`tool/fake_api_server.dart`) and by the demo repositories, so both refuse the same things with
the same error codes. Limits live in `GuardrailLimits`.

| Rule | Limit | Refusal |
|---|---|---|
| Accounts per device | 3 in 30 days | `403 device_suspicious`, device paused, accounts flagged |
| Sign-ins per device | 6 in 24 h (login / logout loops) | `403 device_suspicious` |
| OTP requests | 3 per number per 10 min, 5 per device per hour | `429 rate_limited` |
| Wrong OTP codes | 5, then a 15 min lock | `429 otp_locked` |
| Messages | 30 a minute | `429 rate_limited` |
| Copy-paste spam | Same text (12+ letters) to 5 conversations in an hour | `429 spam_suspected`, sender flagged |
| Swipes | 60 a minute (bots) | `429 rate_limited`, flagged |
| Likes | 100 a day for free accounts | `429 like_limit` |
| Location updates | Once a day | `429 location_cooldown` |
| Fake GPS | Never (`Position.isMocked`) | `422 location_mocked`, flagged |
| Location jumps | Faster than 1000 km/h, or another city (300+ km) twice in a week | `422 location_implausible`, flagged |
| Reports | 3 different reporters | Hidden from discovery until reviewed |

Every refusal reaches the user as a plain-language toast (`lib/app/shell/refusals.dart`),
with "try again in 20 min" style timing when the server sends `retryAt`.

The fake server keeps counters in memory. A production server keeps the same counters in a
shared store (for example Redis) keyed the same way, and sends flagged accounts to moderation.

## Location

- Comes from the phone's GPS only (`GpsLocationService`, `geolocator`). There is no way to type
  a city: setup has only "Use my location", and `PUT /me` ignores `city`.
- City-level: Android asks for coarse location only, the server rounds coordinates to about
  1 km, keeps the nearest city on the profile and never returns coordinates.
- Once a day: Privacy and safety > Location shows when the next update is allowed.

## View-once photos and videos

- On by default for every photo and video (the attach sheet has a "View once" switch).
- The server never sends view-once media in lists, pushes or the send response, not even back
  to the sender. The receiver gets it once from `POST /conversations/{id}/messages/{mid}/open`;
  a second open is `410 already_opened`, the sender cannot open it (`403 not_recipient`), and
  the server deletes the media.
- The sender sees "Not opened yet" / "Opened" (`message.opened` event).
- The viewer is full screen; a video plays once and closes itself. Capture is blocked as above.

## Scam warnings

Received messages that mention money (UPI, gift cards, crypto, "investment"), phone numbers,
other messaging apps or links get a safety tip under them
(`lib/domain/security/message_safety.dart`). Nothing is hidden or blocked: the tip informs.

## Other hardening

- Session tokens and the device id are in the Keychain / Keystore.
- Android backups are off (`allowBackup="false"`), so app data cannot be pulled with `adb backup`.
- Desires stay sensitive data (see `api/openapi.yaml`).

## Tests

- `test/domain/guardrails_test.dart`: every rule and its window.
- `test/data/api_security_test.dart`: the rules over real HTTP and WebSocket against the
  local server, plus view-once end to end.
- `test/features/security_test.dart`: view-once UI, attach sheet, scam tip, device block
  screen, recording shield, screenshot report, location tile.

Native code (`MainActivity.kt`, `DeviceIntegrity.kt`, `AppDelegate.swift`) is not covered by
these tests and must be checked on real devices and an emulator.

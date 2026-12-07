# Implementation status

Branch `claude/laughing-gates-xvlmzx` (app flow from `app-flow-prompt.md`). Flutter 3.47.6, Riverpod 3 + go_router, Synk design system.

## Provenance (read this first)

- **All screens, components, copy and animations are original.** They are built on the Synk design
  system that was copied from `synk-app` (`lib/design_system`).
- A third-party Android APK (`com.getpure.pure_3.34.557`) was inspected **statically only** (manifest,
  permissions, bundled SDK list). It informed one thing: the *feature list* of a dating app (phone
  and Google sign-in, selfie verification, swipe discovery, matches, chat with photos and voice,
  location, paywall, push). Nothing from it was copied: no Lottie files, images, fonts, strings,
  layouts or branding. Its Play Store screenshots were deliberately not used as a visual spec.
- The APK was removed from the product tree (`git rm`, commit `623cfd8`); `*.apk` and `*.aab` are
  git-ignored. It still exists in git history (`d57f3b7`). Removing it from history would need a
  force-push and has not been done.
- If you own the app this was meant to match, port from its **source or design files** instead; that
  is the accurate route and nothing here blocks it.
- **Brand restyle (branch `claude/ecstatic-meitner-6hch80`).** The owner supplied five promo
  screenshots as the visual spec (magenta / orange / violet waves, black ink shapes, cream chips,
  bubbles and photo frames, hand-lettered headings). They were recreated in code by eye: colours,
  layouts and the doodles (crown, hearts, starburst, swallow, sparkle) are new vector drawings, the
  photos are generated placeholders (`PhotoArt`), and the character illustrations (leopard, cat mask)
  were not reproduced. The lettering font is Permanent Marker (Apache 2.0) and the bio serif is Young
  Serif (OFL), the closest open fonts; swap in the original font files if the design uses its own.

## Done

| Area | State |
|---|---|
| Sign-in: splash (restores a saved session), welcome, phone, OTP (resend timer, wrong-code shake), Google shortcut | Working on demo data and on the API |
| Setup: 13 one-question steps (name, birthday 18+, gender with pronouns, interested in, looking for, age + distance, optional consent-first Desires, interests, photos, about, location, optional verify, done); draft saved per step and resumed (saved with `PUT /me` and `PUT /me/desires`) | Working on demo data and on the API |
| Discover: vertical feed (one card per screen, seen tracking, pull to reload), Like and super like, sideways swipe to an in-card details panel, more-options menu (Not for me / Report / Block), filters sheet (looking for, verified-only), full profile, end-of-feed, empty (widen filters), error and loading | Working |
| Match: overlay with three openers from shared interests; the chat opens with the composer focused and the opener filled in; a later match shows a toast with View | Working |
| Matches tab (matches grid, Likes you with Premium lock) | Working |
| Chats tab + chat (text, photo, voice note UI, typing sent and received, day separators, read ticks, openers, unread counts; live over WebSocket in API mode) | Working |
| Desires: private by default, settings under Privacy (visibility, picker of up to 10, delete all), share chosen groups in a chat, see what a match shared and what you have in common | Working on demo data and on the API |
| Safety: report (reasons), block, unmatch | Working |
| Security (see `docs/security.md`): screenshots and screen recording blocked (Android `FLAG_SECURE`; iOS secure layer, capture cover and reporting); emulator / root / jailbreak / debugger / hook detection with a blocked screen in release builds; device id and integrity headers on every request; anti-abuse guardrails shared by server and demo (accounts and sign-ins per device, OTP limits and lockout, message flood and copy-paste spam, swipe and like limits, report-based restriction) with friendly refusal toasts | Dart side tested; native code needs a device check |
| View-once photos and videos: on by default, opened once full screen, "Opened" for both sides, never re-sent by the server | Working on demo data and on the API |
| Location: GPS only (no typed city), once a day, fake-GPS and impossible jumps refused; Privacy shows the next allowed update | Working; GPS needs a device |
| Scam tips under received messages about money, links or moving to another app | Working |
| Profile tab, edit profile, settings, privacy, notifications | Working |
| Premium paywall (plans, benefits, locks across the app) | UI + demo unlock only |
| Melting brand motif: melted header bands on every page, melting Premium poster and card, melting welcome panel and match celebration (`shared/brand/melt_drips.dart`) | Working |
| Profile strength card on Profile; New matches row in Chats; "You matched with…" header at the top of each chat | Working |
| Dark and light themes (golden screenshots now render both), reduced-motion support, screen-reader labels | Working |

## Awaiting a backend or native integration (demo stand-ins are marked in code)

| Need | Stand-in today | Where to plug in |
|---|---|---|
| A production server | The app speaks the Melt API (`api/openapi.yaml` + WebSocket, `lib/data/api/`) when built with `API_BASE_URL`; `tool/fake_api_server.dart` implements it in memory. Without the define: demo repositories in `lib/data/mock/` | build the server to `api/` |
| Google sign-in | demo: straight to setup; API mode: "not set up" toast | `google_sign_in` -> `POST /auth/google` |
| Session expiry while open | calls fail with a toast until the user signs out (`api_client.dart` shortcut) | sign out on a refused refresh |
| Photo picking | "Add photo" adds a generated sample (`photo_source_sheet.dart`) | `image_picker` |
| Real photos | `PhotoArt` generated from a seed | swap `ProfilePhoto.seed` for a URL |
| Reverse geocoding | Nearest of a short list of known cities (`kKnownCities`, `geo.dart`) | server-side geocoding |
| Device attestation | On-device heuristics only (`DeviceIntegrity.kt`, `AppDelegate.swift`) | Play Integrity / App Attest, verified server-side |
| Real media for view once | generated artwork; video is a timed stand-in player | upload + signed one-time URLs, `video_player` |
| Selfie verification | Animation only, then marks verified (`verify_step.dart`) | verification SDK |
| Voice recording | Timer UI, sends a note of that length | `record` |
| Billing | "Unlock for demo" (`premium_screen.dart`) | `in_app_purchase` |
| Push, deep links | not started | `firebase_messaging`, `app_links` |

## Tests

`flutter test`: a widget test per setup step and the full 13-step walk (`setup_flow_test.dart`),
feed gestures, menu, filters and match (`main_flow_test.dart`), chat typing, separators and
desire sharing (`chat_desires_test.dart`), sign-in to first message (`journey_test.dart`), API
round trips including `/me/desires` visibility between two users (`api_flow_test.dart`), every
guardrail and view-once end to end (`guardrails_test.dart`, `api_security_test.dart`,
`security_test.dart`), every
screen at four sizes and large text (`responsive_test.dart`) and light/dark goldens.

All demo data is in `lib/data/mock/`. `kAppName` (`lib/core/config/app_info.dart`) is a working name.

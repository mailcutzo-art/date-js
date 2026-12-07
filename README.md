# date-js

Melt: a Flutter dating app built on the Melt design system (theme "Royal Mischief"). See `design-analysis/melt-design-system.md`.

## Stack

- Flutter 3.47.6 (`.fvmrc` / `.flutter-version`), Dart ^3.13.5
- State: `flutter_riverpod`, routing: `go_router`
- Design system in `lib/design_system` (tokens, theme, shapes, icons, components)
- Backend: the Melt API contract in `api/` (REST + WebSocket), a local fake server in `tool/`

## Layout

```
lib/
  main.dart / bootstrap.dart / app.dart   entry, error hooks, root MaterialApp.router
  app/router, app/shell                   routes, app-wide shell (toasts)
  core/config, core/utils                 EnvConfig (--dart-define), AppLogger
  design_system/                          Melt design system (tokens, shapes, Melt* components)
  domain/                                 models and repository interfaces
  data/mock, data/api                     demo repositories; Melt API client + repositories
  features/                               screens (auth, onboarding, discover, chat, profile, ...)
api/                                      API contract (openapi.yaml, realtime spec)
tool/fake_api_server.dart                 in-memory Melt API for local runs and tests
test/
  design_system/                          component + golden tests
  app/, features/                         router + flow tests (journey_test: log in to chat)
  data/                                   API repositories against the fake server
```

## Commands

```
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=APP_ENV=development
```

Demo data by default. To run on the API: `dart run tool/fake_api_server.dart`, then
`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/v1` (see `api/README.md`).

Android/iOS ids use `com.datejs.date_js`; change them (and the `name` in `pubspec.yaml`) when the product is named.

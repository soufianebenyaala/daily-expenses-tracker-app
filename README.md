# Daily Expenses Tracker

A Flutter app for logging what you spend each day.



## Status

Following the development backlog task by task. Done: T00-T25 (conventions,
environment config, Supabase schema with RLS, app shell with routing, theme,
DI and English/French/Arabic localization, Drift local database and
repositories, email/password authentication). Feature screens after sign-in
are placeholders until their tasks.

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel).
Targets Android and iOS (the `web/` folder is kept for quick UI checks only).

```bash
flutter pub get
cp env/example.json env/dev.json                     # fill in Supabase URL and publishable key
flutter run --dart-define-from-file=env/dev.json     # pick a device or emulator
flutter test
```

Without a config file the app opens a configuration error screen. Details in
[env/README.md](env/README.md).

Before opening a pull request, also run `flutter analyze` (must be clean) and
`dart format --output=none --set-exit-if-changed lib test`. All commands,
naming rules and the generated-code policy are in
[docs/CONVENTIONS.md](docs/CONVENTIONS.md). Architecture decisions are in
[docs/adr/0001-architecture.md](docs/adr/0001-architecture.md).

## Project layout

```
lib/
  main.dart        bootstrap: reads config, starts the app
  app/             App widget, router, theme, localization
  core/            config, database, di, errors, network, sync, utils, widgets
  features/        auth, dashboard, transactions, categories, budgets,
                   statistics, settings, sync (each with data/domain/presentation)
  l10n/            translations (en, fr, ar)
supabase/          SQL migrations and tests (from phase 1)
docs/              ADRs and conventions
env/               build-time config (only example.json is committed)
```

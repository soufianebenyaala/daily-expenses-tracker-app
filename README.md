# Daily Expenses Tracker

A Flutter app for logging what you spend each day.



## Status

Following the development backlog task by task. Done so far: T00 inspection,
T01 architecture decisions, T02 conventions, T03 folder structure, T04
environment configuration. No features yet; the app shows a placeholder screen.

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

# Daily Expenses Tracker

A Flutter app for logging what you spend each day.

> **Status: starter project.** This is a fresh `flutter create` scaffold with a
> minimal placeholder screen. The features below are a first guess and will
> change as requirements are decided.

## What's here now

- Home screen showing today's total and a list of expenses
- Add an expense (title and amount) from the + button
- Data lives in memory only, so it resets when the app restarts

## Possible next steps (not decided yet)

- Save expenses on the device (for example `sqflite`, `hive` or `shared_preferences`)
- Categories, and daily, weekly and monthly summaries
- Edit and delete expenses
- Charts of spending over time

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel).

```bash
flutter pub get
flutter run        # pick a device or emulator
flutter test       # run the widget tests
```

Before opening a pull request, also run `flutter analyze` (must be clean) and
`dart format --output=none --set-exit-if-changed lib test`. All commands,
naming rules and the generated-code policy are in
[docs/CONVENTIONS.md](docs/CONVENTIONS.md). Architecture decisions are in
[docs/adr/0001-architecture.md](docs/adr/0001-architecture.md).

## Project layout

```
lib/
  main.dart              app entry point and theme
  models/expense.dart    Expense data class
  screens/home_screen.dart  home screen and add-expense dialog
test/
  widget_test.dart       widget test for adding an expense
```

Platform folders (`android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/`) come from `flutter create`.

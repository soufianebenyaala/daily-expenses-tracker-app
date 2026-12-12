# Project conventions

Architecture decisions are in [ADR 0001](adr/0001-architecture.md). This page
covers day-to-day code conventions and commands.

## Formatting

- `dart format` is the only formatter. Page width 80, trailing commas preserved
  (configured in `analysis_options.yaml`).
- CI and pull requests must pass `dart format --output=none --set-exit-if-changed lib test`.

## Static analysis

- `flutter analyze` must report **no issues** before a PR is merged.
- Rules: `flutter_lints` plus the extra rules in `analysis_options.yaml`
  (strict casts/inference/raw types, `package:` imports, `prefer_final_locals`,
  `unawaited_futures`, `avoid_print`, and others).
- Do not silence a rule file-wide with `// ignore_for_file:` unless the file is
  generated. A single-line `// ignore:` needs a short reason next to it.

## Naming

| Thing | Convention | Example |
|---|---|---|
| Files and folders | `snake_case` | `transaction_repository.dart` |
| Classes, enums, typedefs | `UpperCamelCase` | `TransactionRepository` |
| Variables, functions, enum values | `lowerCamelCase` | `amountMinor`, `TransactionType.expense` |
| Constants | `lowerCamelCase` (no `SCREAMING_CAPS`) | `defaultCurrency` |
| Repository contract / implementation | `XRepository` / `XRepositoryImpl` | `BudgetRepositoryImpl` |
| Data sources | `XLocalDataSource`, `XRemoteDataSource` | `TransactionRemoteDataSource` |
| Use cases | verb phrase, one public `call` | `AddTransaction` |
| Bloc files | `x_bloc.dart`, `x_event.dart`, `x_state.dart` | `auth_bloc.dart` |
| Cubit files | `x_cubit.dart`, `x_state.dart` | `sync_status_cubit.dart` |
| Pages / widgets | `XPage` for routes, `XView`/`XCard`/... for parts | `DashboardPage` |
| Money fields | suffix `Minor` for minor units | `openingBalanceMinor` |
| Database columns (SQL) | `snake_case` | `amount_minor` |

Tests mirror the `lib/` path and end in `_test.dart`
(`lib/features/auth/domain/usecases/sign_in.dart` →
`test/features/auth/domain/usecases/sign_in_test.dart`).

## Imports

- Inside `lib/`, always use `package:daily_expenses_tracker/...` imports.
- Material widgets come from `package:material_ui/material_ui.dart`
  (`package:flutter/material.dart` is deprecated since Flutter 3.47).
- Layer rules from ADR 0001 apply: `domain/` imports no Flutter, Supabase or
  Drift packages; only `data/` and `core/network` import `supabase_flutter`.

## Localization and UI

- Every user-facing string lives in `lib/l10n/app_en.arb`, `app_fr.arb` and
  `app_ar.arb`; access it with `AppLocalizations.of(context)`. After editing
  an ARB file run `flutter gen-l10n` (output in `lib/l10n/generated`, committed).
- Arabic is right-to-left. Use `EdgeInsetsDirectional`, `AlignmentDirectional`
  and `start`/`end` instead of `left`/`right`.
- Format money with `MoneyFormatter` and dates with `DateFormatter`
  (`lib/core/utils/formatters.dart`), never with string concatenation.
- Spacing, radii and colours come from `lib/app/theme/` (`AppSpacing`,
  `AppRadii`, the theme's `ColorScheme`, `AppSemanticColors`). Reuse shared
  widgets in `lib/core/widgets/` (buttons, inputs, cards, loading, empty and
  error states).

## Money

- Amounts are `int` minor units (`amountMinor`). TND has 3 decimals (millimes).
- Never use `double` to store, sum or compare money. Convert to a decimal string
  only for display.

## Generated code

- Generated files (`*.g.dart` from Drift and others, localization output) are
  **committed**, so a fresh clone builds without running code generation first.
- They are excluded from analysis and must never be edited by hand.
- After changing a Drift table or another annotated source, regenerate and commit
  the result in the same PR:

```bash
dart run build_runner build --delete-conflicting-outputs   # one-off
dart run build_runner watch --delete-conflicting-outputs   # while developing
```

### Local database migrations (Drift)

1. Change the tables in `lib/core/database/tables/`.
2. Bump `schemaVersion` in `lib/core/database/app_database.dart`.
3. Run `dart run build_runner build --delete-conflicting-outputs`, then
   `dart run drift_dev make-migrations`. This writes a new snapshot to
   `drift_schemas/` and generated test helpers.
4. Add the upgrade step in `migration.onUpgrade` (`if (from < N) ...`).
5. Run `flutter test test/core/database`. `migration_test.dart` migrates every
   older snapshot to the current version and validates the result. Add a data
   preservation test for any change that transforms existing rows.
6. Commit the snapshot, the generated files and the tests together.

Never edit or delete a committed snapshot.

## Secrets and environment config

- Never commit real Supabase URLs/keys, signing keys or store credentials.
  `.gitignore` excludes `env/*.json` (except `env/example.json`), `.env*`,
  keystores, `key.properties` and provisioning files.
- The Flutter app only ever gets the Supabase project URL and the
  publishable/anon key. The `service_role` key must never appear in the app,
  repository, build config or logs.
- Build-time configuration: see [env/README.md](../env/README.md).

## Commands

```bash
flutter pub get                                   # install dependencies
flutter analyze                                   # static analysis (must be clean)
dart format lib test                              # format code
dart format --output=none --set-exit-if-changed lib test   # check formatting
flutter test                                      # all tests
flutter test test/path/to/file_test.dart          # one test file
flutter test --coverage                           # tests with coverage in coverage/
dart run build_runner build --delete-conflicting-outputs   # regenerate code
```

## Git workflow

- One branch and pull request per backlog task, or per small group of related
  tasks. `master` must build and pass analysis and tests after every merge.
- PR descriptions list the task IDs, files changed, decisions, test results and
  open issues.
- SQL migrations live in `supabase/migrations/` and are committed; no
  dashboard-only schema changes.

# Daily Expenses Tracker

A free Flutter app for logging daily income and expenses, with an offline-first
local database that syncs to Supabase. Android and iOS; English, French and
Arabic (right-to-left).

Status: **1.0.0 release candidate**. Backlog tasks T00–T72 are done. See
[docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md) for features and known
limitations.

## Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install), stable channel
  (developed on 3.50). Android SDK for Android builds; macOS with Xcode for iOS.
- A Supabase project (free tier is enough).
- For the database tests: PostgreSQL 16 locally, or just rely on CI.

## Setup

```bash
flutter pub get
cp env/example.json env/dev.json     # fill in the Supabase URL and publishable key
flutter run --dart-define-from-file=env/dev.json
```

### Environment variables

Passed at build time with `--dart-define-from-file=env/<name>.json`. Real files
are git-ignored. Details in [env/README.md](env/README.md).

| Key | Value |
|---|---|
| `APP_ENV` | `local`, `development` or `production` (production requires https) |
| `SUPABASE_URL` | Project URL (Supabase → Project Settings → API) |
| `SUPABASE_PUBLISHABLE_KEY` | Publishable / anon key. **Never** the service_role or secret key; the app refuses to start with one |

### Database migrations

SQL migrations live in [supabase/migrations](supabase/migrations) and must be
applied in filename order to every Supabase project:

| Migration | Adds |
|---|---|
| `…000000_core_schema` | profiles, wallets, categories, transactions, budgets |
| `…000100_profile_provisioning` | profile created at sign-up |
| `…000200_row_level_security` | RLS: users only see their own rows |
| `…000300_integrity_checks` | wallet/category ownership and type checks |
| `…000400_seed_system_categories` | built-in categories |
| `…000500_default_wallet` | default Cash wallet per user |
| `…000600_category_rules` | unique names, fixed type, deactivation |
| `…000700_preferences_and_account` | sign-up language, `delete_my_account()` |

Apply them with the Supabase CLI (`supabase db push`), the SQL editor, or the
Supabase MCP tools. Then add the auth redirect URL
`com.soufianebenyaala.dailyexpenses://auth-callback` under Authentication → URL
configuration.

The local Drift database migrates itself on app start (schema v3, upgrade
tests in `test/core/database/migrations`).

## Tests

```bash
flutter analyze                                   # must be clean
dart format --output=none --set-exit-if-changed lib test
flutter test --timeout 60s                        # unit, bloc, widget, sync, acceptance
PGURL=postgres://user:pass@localhost/postgres supabase/tests/run_local.sh   # migrations + RLS
python3 tool/check_no_secrets.py                  # no Supabase secret keys anywhere
```

GitHub Actions runs all of these on every pull request
([.github/workflows/ci.yml](.github/workflows/ci.yml)).

## Project layout

```
lib/
  main.dart        bootstrap: reads config, starts the app
  app/             app widget, router, shell, theme
  core/            auth scope, config, database (Drift), DI, errors, money, network, utils, widgets
  features/        auth, budgets, categories, dashboard, settings, statistics,
                   sync, transactions, wallets (each with data/domain/presentation)
  l10n/            translations (en, fr, ar)
supabase/          SQL migrations and RLS tests
test/              tests, mirroring lib/ (plus acceptance/ and domain/)
tool/              check_no_secrets.py
docs/              architecture, conventions, sync, privacy, release
env/               build-time config (only example.json is committed)
```

## Documentation

- [Architecture decisions](docs/adr/0001-architecture.md)
- [Conventions and commands](docs/CONVENTIONS.md)
- [Offline sync and conflict policy](docs/SYNC.md)
- [Privacy, sign-out and account deletion](docs/PRIVACY.md)
- [Release guide: signing, store privacy answers, device checklist](docs/RELEASE.md)
- [Release notes and known issues](docs/RELEASE_NOTES.md)

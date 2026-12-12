# ADR 0001: Application architecture

- **Status:** Accepted
- **Date:** 2026-12-12
- **Source of truth:** `Daily_Expenses_Tracker_Supabase_Specification.docx` v1.1 (sections 2, 5, 6, 9 and 13)

## Context

The app is a free, personal, offline-capable income and expense tracker for
Android and iOS. Users must be able to record an expense in under five seconds,
keep working without a connection, and see their data on every device they sign
in to. Money must be exact (integer minor units; TND has three decimals), and
each user's records must be isolated on the server.

## Decisions

| Concern | Decision |
|---|---|
| Architecture | Clean Architecture, organised feature-first |
| State management | `flutter_bloc` (Bloc for event-driven flows, Cubit for simple state) |
| Dependency injection | `get_it`, all registrations in `lib/core/di/injection.dart` |
| Navigation | `go_router`, with auth-aware redirects and a tab shell |
| Cloud backend | Supabase Auth + PostgreSQL with Row Level Security |
| Local storage | Drift (SQLite) as cache and offline write store |
| Sync model | Local-first writes, background push/pull, last-write-wins on `updated_at` (MVP) |
| Money | `int` minor units everywhere; no `double` for stored or computed amounts |

## Module layout

```
lib/
  main.dart                 bootstrap only: config, DI, runApp
  app/                      App widget, router, theme, localization
  core/                     cross-feature code: database, network, sync, di, errors, utils, widgets
  features/<feature>/
    domain/                 entities, repository contracts, use cases
    data/                   models, local (Drift) and remote (Supabase) data sources, repository implementations
    presentation/           blocs/cubits, pages, feature widgets
```

Features: `auth`, `dashboard`, `transactions`, `categories`, `budgets`,
`statistics`, `settings`, `sync`. A feature may depend on another feature's
**domain** layer only, never on its data or presentation layers.

## Dependency direction

```
presentation  ──►  domain  ◄──  data
     │                              │
     └──── (via get_it) ────────────┘
```

- **domain** depends on nothing else in the app and on no framework packages:
  no Flutter, no Supabase, no Drift. Allowed: pure Dart, `equatable`, `meta`.
- **data** depends on domain (implements its contracts) and on Supabase and Drift.
- **presentation** depends on domain (calls use cases, reads entities) and Flutter.
  It never imports anything from `data/`.
- **core** may be used by any layer, but `core/database` and `core/network` are
  only imported from `data/` and `core/di`.
- Wiring of concrete implementations happens only in `core/di`.

## Layer responsibilities

### Domain
- Entities: immutable business objects (`Transaction`, `Category`, `Wallet`,
  `Budget`, `Money`), with value validation (amount > 0, type matches category).
- Repository contracts: abstract classes describing what the app needs, for
  example `Stream<List<Transaction>> watchTransactions(TransactionFilter f)`.
- Use cases: one public operation each (`AddTransaction`, `GetMonthlyBudget`).
  All financial calculations (balance, budget progress, savings rate) live here
  and are unit tested.
- Errors are returned as typed failures, not raw exceptions from libraries.

### Data
- Remote data sources: thin wrappers around `SupabaseClient` queries. RLS on the
  server enforces ownership; the client still sends `user_id` explicitly.
- Local data sources: Drift DAOs with typed, parameterised queries and reactive
  streams.
- Models/mappers: convert between Drift rows, Supabase JSON and domain entities.
  Sync metadata stays in the data layer.
- Repository implementations: coordinate local and remote sources (strategy below)
  and map library exceptions to domain failures.

### Presentation
- Blocs/Cubits hold UI state and call use cases. They never touch Supabase,
  Drift or HTTP.
- Pages and widgets render state and dispatch events. No business logic,
  no data access, no money arithmetic beyond formatting.

## Local-first repository strategy

1. **Reads** always come from Drift, exposed as streams, so screens work offline
   and update reactively.
2. **Writes** go to Drift first, inside a Drift transaction, with a client-generated
   UUID and `sync_status = pending_*`. The UI reports success immediately.
3. **Push:** the sync service sends pending creates, updates and soft deletes to
   Supabase when a connection is available, then marks rows `synced` and stores
   the server `updated_at`.
4. **Pull:** after sign-in and on reconnect, the sync service fetches rows changed
   since the last cursor (`updated_at`) and upserts them into Drift.
5. **Conflicts (MVP):** last-write-wins on `updated_at`. Simultaneous edits on two
   devices can lose one edit; this limitation is accepted for the MVP and documented.
6. **Failures:** transient errors retry with bounded backoff. Unsynced changes are
   never discarded silently; the last error is kept for diagnostics and surfaced
   as a sync status.
7. **Deletes** are soft deletes (`deleted_at`) so offline deletes propagate.

## Rule: widgets never access Supabase directly

- Only files under `features/*/data/`, `core/network/` and `core/di/` may
  import `package:supabase_flutter`.
- `core/di` registers the client; nothing else reads it from `get_it`.
- Enforced by `test/architecture/layer_rules_test.dart`.
- Code review checks this, and a CI check will grep for violations once CI exists.

## Consequences

- More files and indirection than a simple app, in exchange for testable
  business logic and a clear place for sync.
- Offline sync and conflict handling are a separate milestone (backlog phase 10);
  offline support is not claimed until its tests pass.
- Generated code (Drift) is committed so the project builds without running
  `build_runner` first (see `docs/CONVENTIONS.md`).

## Open decisions recorded here

- **Preferences location:** user preferences live in `public.profiles` only, not a
  separate `user_settings` table (spec 4.1 requires choosing one).

# Supabase backend

Cloud source of truth for signed-in users (spec section 4). Everything here is
version-controlled; no dashboard-only schema changes.

## Project

| Item | Value |
|---|---|
| Project | `daily-expenses-tracker` (ref `ofmblmvmclzoktszwsiv`) |
| Region | `eu-central-1` (Frankfurt) |
| URL | `https://ofmblmvmclzoktszwsiv.supabase.co` |
| Client key | Publishable key from Dashboard → Project Settings → API keys. Goes in `env/dev.json` (git-ignored). |

Never put the `service_role` / secret key in the app, this repository, build
config or logs.

## Migrations

Applied in order (file name = order):

| File | Task | Content |
|---|---|---|
| `20261212000000_core_schema.sql` | T06 | profiles, wallets, categories, transactions, budgets; UUID keys, FKs, BIGINT minor units, checks, indexes, unique monthly budget, `updated_at` triggers |
| `20261212000100_profile_provisioning.sql` | T07 | `handle_new_user` trigger: one profile per Auth user, fixed empty `search_path` |
| `20261212000200_row_level_security.sql` | T08 | RLS on every table; owner-only access; system categories read-only; no anon access |
| `20261212000300_integrity_checks.sql` | T09 | Triggers: wallet/category ownership, category type = transaction type, currency = wallet currency, budgets only on expense categories |
| `20261212000400_seed_system_categories.sql` | T10 | 12 system categories (8 expense, 4 income) with fixed UUIDs; idempotent upsert |
| `20261212000500_default_wallet.sql` | T25 | `wallets.is_default` + one default per user; signup trigger creates the Cash wallet; `ensure_user_defaults()` RPC repairs older accounts idempotently |
| `20261212000600_category_rules.sql` | T26-T29 | Active custom names unique per user and type (case-insensitive); trigger blocks type changes and reuse of a default category name |
| `20261221000000_category_hierarchy.sql` | Subcategories | `categories.parent_id` (self FK, `ON DELETE RESTRICT`) and `deleted_at` tombstone; trigger refuses self-parenting, cycles, type mismatch, cross-user parents and deleting a category that still has live subcategories, transactions or budgets; duplicate names now unique per parent; new transactions/budgets cannot target a deleted category. Additive: existing rows become roots, ids unchanged. RLS policies unchanged |
| `20261221000100_default_expense_subcategories.sql` | Default hierarchy | 52 built-in expense rows in 3 levels (Food & Groceries, Fast Food & Snacks, Drinks, Restaurants & Traditional Food, Household Bills) with fixed UUIDv5 ids matching `lib/core/database/seed_data.dart`. Reuses the existing Bills id as Household Bills. Idempotent upsert by id, parents first; new partial unique index keeps built-in names unique per type and parent (user categories unaffected). RLS unchanged |

Money is stored in minor units: TND has 3 decimals, so `12.500 TND` = `12500`.

Preferences live in `profiles` only (no `user_settings` table), as recorded in
`docs/adr/0001-architecture.md`.

To apply to a new project, run the files in order in the SQL editor, or with
the Supabase CLI: `supabase link --project-ref <ref>` then `supabase db push`.

## Tests

`tests/default_categories_test.sql` checks the default expense hierarchy:
roots, parents, flags, no duplicates, idempotent re-run with stable ids,
custom subcategories under defaults, read-only defaults, cross-user isolation
and transaction type matching.

`queries/default_category_tree.sql` is a read-only query for the SQL Editor
that prints the built-in tree and integrity counters.

`tests/category_hierarchy_test.sql` checks nested categories (system and
custom parents), self-parenting, cycles, type mismatches, cross-user parents,
sibling-scoped names, safe deletion and account deletion with nested rows.

`tests/rls_test.sql` checks, with two users and the anon role: profile
provisioning (including rollback when it fails), owner-only reads/updates/
deletes, system categories read-only, custom categories owner-only, wallet and
category ownership, type matching, unique monthly budget, `updated_at`
maintenance and idempotent seeding.

Run against a throwaway local PostgreSQL (16+). `tests/supabase_shim.sql`
fakes the `auth` schema and roles; never run it on Supabase.

```bash
PGURL=postgres://user:pass@localhost/postgres supabase/tests/run_local.sh
```

## Auth settings (T05)

Configured in Dashboard → Authentication:

- **Email provider:** enabled (default), with "Confirm email" on.
- **Site URL / Redirect URLs:** add the app deep link used for email
  confirmation and password reset:
  `com.soufianebenyaala.dailyexpenses://auth-callback`
  (handled by the Android intent filter and iOS URL type; `supabase_flutter`
  completes the PKCE exchange and the app shows the new-password screen).
- Password minimum length: 8 or more recommended (Authentication → Policies /
  Providers → Email).

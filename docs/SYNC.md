# Offline sync (T52–T59)

The app is local-first: every screen reads Drift, and every change is saved
locally before anything goes to Supabase. Sync runs in the background.

## What is synced

`wallets`, custom `categories`, `transactions` and `budgets` of the signed-in
user. System categories are seeded locally with the same ids as on the server
and never uploaded or pulled: `AppDatabase.seedSystemCategories` upserts the
bundled list (`seed_data.dart`, parents first) on every open, so app updates
bring new built-in categories and subcategories to existing installs. User
rows are never touched by the seed. Profiles (preferences) follow with Settings (T60).

## Local metadata (Drift, never sent to Supabase)

| Column | Meaning |
| --- | --- |
| `sync_status` | `pendingCreate`, `pendingUpdate`, `pendingDelete` or `synced` |
| `local_updated_at` | Device time of the latest local change |
| `server_updated_at` | Server `updated_at` last seen for the row |
| `last_sync_error` | Safe code only: `duplicate`, `forbidden`, `invalid`, `unknown` |
| `sync_attempts` | Refusals since the last success; 5 = waits for a manual retry |

`sync_cursors` stores, per user and table, the exact server `updated_at` and
id of the last pulled row (keyset cursor).

## A sync run

1. **Pull** each table in foreign-key order (wallets, categories,
   transactions, budgets): rows with (`updated_at`, `id`) after the cursor,
   500 per page, filtered by `user_id` (RLS enforces the same on the server).
2. **Upload** pending rows oldest first with `upsert` by id. Deletes are soft
   (`deleted_at`), so they propagate like updates. The server sets
   `updated_at`; the row is then marked synced, unless it was edited again
   during the upload, in which case it stays pending.

Categories upload **parents before children** (ordered by depth in the local
hierarchy), so the server never sees a subcategory before its parent. Category
tombstones upload **last**, after the transactions and budgets that stopped
using them. Pulled pages can deliver a child before its parent; locally
`parent_id` has no foreign key and a missing parent is treated as a root until
it arrives.

Network errors are retried 3 times (1 s, 2 s backoff), then the run stops and
reports "offline". Nothing local is discarded. Server refusals mark only that
row as failed and the run continues.

## When sync runs

After sign-in, when connectivity returns, when the app comes back to the
foreground, 3 seconds after local changes (batched), and when the user taps
**Sync now / Try again**. Runs never overlap; a request during a run schedules
one more run.

## Conflict policy (MVP: last write wins)

When a pulled server row meets a local row:

- Local row without pending changes: the server version replaces it.
- Local row with pending changes:
  - if the server row has not changed since this device last synced it, the
    local edit is kept and uploaded (no conflict);
  - otherwise the newer of local `local_updated_at` and server `updated_at`
    wins; on a tie the server wins.
- Two devices creating the **same month's budget**: one row remains, on the
  server's id, with the newer amount.
- Two devices creating the **same custom category** (same name and type):
  local transactions and budgets move to the server's category id and the
  local duplicate is removed.

- **Category hierarchy** (`parent_id` is part of the row, so moves follow
  the same last-write-wins rule):
  - a parent **deleted** on one device while another device still has live
    subcategories, transactions or budgets under it: the second device
    restores the category and uploads the restore, so nothing unsynced
    loses its category;
  - two devices **moving categories under each other** offline: the move
    already on the server wins and the other device's crossing category moves
    to the top level (the server refuses cycles in any case);
  - duplicate custom categories are merged only between siblings (same
    parent); their subcategories move to the kept id.

**Known limitations.** Device clocks are compared with the server clock, so a
phone whose clock is far off can win or lose a real conflict unfairly. Local
timestamps have one-second precision. Whole rows win, not individual fields.

## Tests

`test/features/sync/sync_test.dart` runs two devices against an in-memory
server (`test/helpers/fake_sync_remote.dart`) that mimics RLS, unique indexes,
integrity checks and server timestamps: offline create/edit/delete, restart
with pending changes, pagination, user isolation, conflicts, retries and
duplicate budgets/categories. `category_hierarchy_sync_test.dart` covers nested
categories created offline, parent-first upload, moves, deleted parents with
new children elsewhere, crossed moves and tombstone ordering.

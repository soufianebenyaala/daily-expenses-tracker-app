# Privacy, sign-out and account deletion (T65)

## Where data lives

| Place | What | Why |
| --- | --- | --- |
| This device (Drift/SQLite) | Profile preferences, wallets, categories, transactions, budgets, sync metadata | Local-first: the app works offline (ADR 0001, docs/SYNC.md) |
| Supabase (eu-central-1) | The same records in `public.*` tables | Backup and other devices |

Every user-owned table has Row Level Security: a signed-in user can read and
write only their own rows, and anonymous clients see nothing (tested in
`supabase/tests/rls_test.sql`). The app ships only the project URL and the
publishable key; the service_role key is never used by the client.

The Settings > Privacy and data screen explains this to the user in English,
French and Arabic.

## Sign-out

Decided in T24: the local cache belongs to one account and is deleted on
sign-out (`AppDatabase.clearUserData`), so the next person to sign in on the
device cannot see it. If changes have not been synced yet, the app shows how
many would be lost and asks first.

## Account deletion

- Settings > Privacy and data > Delete account. The user must tick "I
  understand…" before the delete button is enabled.
- The app calls the `public.delete_my_account()` database function
  (migration `20261212000700`). It runs as security definer, refuses anonymous
  callers, and deletes only `auth.users` where `id = auth.uid()`.
- Every user-owned table references `auth.users` with `ON DELETE CASCADE`, so
  the profile, wallets, categories, transactions and budgets are removed in the
  same statement. Nothing is kept in the cloud.
- After the server confirms, the session ends on this device and the local
  cache is cleared. Unsynced local changes are discarded with the account.
- Deletion needs a connection. If it fails, nothing is deleted (cloud or
  local) and the user sees an error.
- It cannot be undone. There is no export yet (CSV/PDF export is a future
  release in the spec), so the dialog says the data is deleted for good.

## Not included yet

- Data export and user-initiated backup/restore (spec: future releases).
- Local budget reminders (T64): optional in the spec and left out of the MVP.
  They need `flutter_local_notifications`, native Android/iOS setup and device
  testing, which can't be done in this environment. If added later:
  ask for notification permission only when the user turns reminders on,
  provide an off switch in Settings, and schedule in the device time zone.

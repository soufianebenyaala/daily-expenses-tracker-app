-- T08: Row Level Security for every user-owned table.
-- Users can only read and write rows they own. Shared system categories
-- (user_id null) are readable by signed-in users and never writable by clients.
-- Signed-out (anon) clients have no access to any table.

alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.categories enable row level security;
alter table public.transactions enable row level security;
alter table public.budgets enable row level security;

-- Profiles are created by the signup trigger and removed with the auth user.
create policy "profile owner read" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "profile owner update" on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "wallet owner access" on public.wallets
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "transaction owner access" on public.transactions
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "budget owner access" on public.budgets
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Read shared system categories and own custom categories.
create policy "read system and own categories" on public.categories
  for select to authenticated
  using (user_id is null or user_id = (select auth.uid()));
-- Write only own categories. System rows (user_id null) never match.
create policy "insert own categories" on public.categories
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "update own categories" on public.categories
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "delete own categories" on public.categories
  for delete to authenticated using (user_id = (select auth.uid()));

-- Anonymous (signed-out) clients get nothing.
revoke all on public.profiles, public.wallets, public.categories,
  public.transactions, public.budgets from anon;

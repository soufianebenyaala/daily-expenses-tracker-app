-- T25: exactly one default Cash wallet per user, created idempotently.
--
-- * wallets.is_default + a partial unique index guarantee at most one
--   default wallet per user, even if provisioning runs twice.
-- * The signup trigger now also creates the default wallet (currency from
--   the profile, TND by default).
-- * ensure_user_defaults() lets the app repair older accounts on sign-in.
--   It runs with the caller's rights, so RLS still applies, and only ever
--   touches the caller's own rows.

alter table public.wallets
  add column is_default boolean not null default false;

create unique index wallets_one_default_per_user
  on public.wallets (user_id) where is_default;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id)
  on conflict (id) do nothing;

  insert into public.wallets (user_id, name, currency, is_default)
  select new.id, 'Cash', p.preferred_currency, true
  from public.profiles p
  where p.id = new.id
  on conflict (user_id) where is_default do nothing;

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

create or replace function public.ensure_user_defaults()
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  -- Profiles cannot be inserted by clients (no insert policy); the signup
  -- trigger creates them. Only the wallet is repaired here.
  insert into public.wallets (user_id, name, currency, is_default)
  select uid, 'Cash', p.preferred_currency, true
  from public.profiles p
  where p.id = uid
  on conflict (user_id) where is_default do nothing;
end;
$$;

revoke execute on function public.ensure_user_defaults() from public, anon;
grant execute on function public.ensure_user_defaults() to authenticated;

-- T06: core schema for the Daily Expenses Tracker.
-- Source: specification v1.1, sections 4.1-4.2.
--
-- Money: every amount is a BIGINT in minor units of its currency.
-- TND has three decimal places, so 12.500 TND is stored as 12500 (millimes).
-- Currency codes are ISO 4217 (three upper-case letters).
--
-- Design decision (spec 4.1 asks to pick one): user preferences live in
-- public.profiles only. There is no user_settings table.
--
-- All tables use UUID primary keys. Clients may supply their own UUIDs so a
-- record has the same id locally and remotely (spec 5.1 step 7).


-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  preferred_currency text not null default 'TND' check (preferred_currency ~ '^[A-Z]{3}$'),
  language text not null default 'en' check (language in ('en', 'fr', 'ar')),
  theme text not null default 'system' check (theme in ('system', 'light', 'dark')),
  -- ISO 8601 weekday: 1 = Monday ... 7 = Sunday.
  first_day_of_week smallint not null default 1 check (first_day_of_week between 1 and 7),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  currency text not null default 'TND' check (currency ~ '^[A-Z]{3}$'),
  opening_balance_minor bigint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  archived_at timestamptz
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  -- null user_id = shared system category (read-only for clients).
  user_id uuid references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  type text not null check (type in ('income', 'expense')),
  icon text not null default 'circle',
  color text not null default '#808080' check (color ~ '^#[0-9A-Fa-f]{6}$'),
  is_default boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Only system categories can be defaults.
  constraint categories_default_is_system check (not is_default or user_id is null)
);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  wallet_id uuid not null references public.wallets(id),
  category_id uuid not null references public.categories(id),
  amount_minor bigint not null check (amount_minor > 0),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  type text not null check (type in ('income', 'expense')),
  title text not null default '',
  notes text,
  occurred_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  -- null category_id = overall monthly budget (the only kind in the MVP).
  category_id uuid references public.categories(id),
  amount_minor bigint not null check (amount_minor > 0),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  month smallint not null check (month between 1 and 12),
  year smallint not null check (year between 2000 and 2100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- ---------------------------------------------------------------------------
-- Indexes
-- ---------------------------------------------------------------------------

create unique index budgets_unique_scope
  on public.budgets (user_id, coalesce(category_id, '00000000-0000-0000-0000-000000000000'::uuid), year, month)
  where deleted_at is null;

create index transactions_user_date_idx on public.transactions (user_id, occurred_at desc);
create index transactions_user_category_idx on public.transactions (user_id, category_id);
create index transactions_wallet_idx on public.transactions (wallet_id);
-- Incremental pull for sync (spec 5.1 step 6).
create index transactions_user_updated_idx on public.transactions (user_id, updated_at);
create index wallets_user_updated_idx on public.wallets (user_id, updated_at);
create index categories_user_updated_idx on public.categories (user_id, updated_at);
create index budgets_user_updated_idx on public.budgets (user_id, updated_at);
create index budgets_category_idx on public.budgets (category_id);

-- ---------------------------------------------------------------------------
-- updated_at maintenance (server clock is the sync reference)
-- ---------------------------------------------------------------------------

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_set_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger wallets_set_updated_at before update on public.wallets
  for each row execute function public.set_updated_at();
create trigger categories_set_updated_at before update on public.categories
  for each row execute function public.set_updated_at();
create trigger transactions_set_updated_at before update on public.transactions
  for each row execute function public.set_updated_at();
create trigger budgets_set_updated_at before update on public.budgets
  for each row execute function public.set_updated_at();

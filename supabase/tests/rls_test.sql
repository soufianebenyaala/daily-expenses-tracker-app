-- Backend tests for T06-T10: schema constraints, profile provisioning,
-- RLS (two users + anon), integrity checks and idempotent seed.
-- Runs as a superuser; switches to the authenticated/anon roles per check.
-- Every check raises an exception on failure, so a clean run = all passed.
\set ON_ERROR_STOP on

insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a@test.local'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'b@test.local');

create function pg_temp.as_user(uid text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', uid, false);
  execute 'set role authenticated';
end $$;

-- T07: signup trigger created exactly one profile per user.
do $$ begin
  assert (select count(*) from public.profiles) = 2, 'profiles not created';
  assert (select count(*) from public.profiles
          where id = 'aaaaaaaa-0000-0000-0000-000000000001') = 1, 'duplicate profile';
end $$;

-- T07: if profile creation fails, the auth user insert is rolled back too.
begin;
create or replace function public.handle_new_user() returns trigger
  language plpgsql security definer set search_path = '' as $$
  begin raise exception 'simulated profile failure'; end $$;
do $$ begin
  begin
    insert into auth.users (id, email) values ('cccccccc-0000-0000-0000-000000000003', 'c@test.local');
    raise exception 'FAIL: signup succeeded although profile creation failed';
  exception when raise_exception then
    if sqlerrm like 'FAIL:%' then raise; end if;
  end;
  assert not exists (select 1 from auth.users where id = 'cccccccc-0000-0000-0000-000000000003'),
    'FAIL: orphan auth user left behind';
end $$;
rollback;

-- T10: seeds are idempotent (re-run the seed files in order) and categories
-- are distinct: 12 original + 52 from the default expense hierarchy.
\ir ../migrations/20261212000400_seed_system_categories.sql
\ir ../migrations/20261221000100_default_expense_subcategories.sql
do $$ begin
  assert (select count(*) from public.categories where user_id is null) = 64, 'FAIL: seed not idempotent';
  assert (select count(*) from public.categories where user_id is null and type = 'expense') = 60, 'expense set';
  assert (select count(*) from public.categories where user_id is null and type = 'income') = 4, 'income set';
end $$;

-- T25: signup created exactly one default Cash wallet per user, and
-- ensure_user_defaults() is idempotent.
do $$ begin
  assert (select count(*) from public.wallets where is_default) = 2, 'FAIL: default wallets not created';
end $$;
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001') \gset ignored_
select public.ensure_user_defaults() \gset ignored_
select public.ensure_user_defaults() \gset ignored_
do $$ begin
  assert (select count(*) from public.wallets) = 1, 'FAIL: duplicate default wallet';
  assert (select name from public.wallets) = 'Cash', 'FAIL: wallet name';
end $$;
reset role;
set role anon;
do $$ begin
  begin
    perform public.ensure_user_defaults();
    raise exception 'FAIL: anon called ensure_user_defaults';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;


-- User A adds an expense.
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001') \gset ignored_
insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
select auth.uid(), w.id, '1453d32b-bcc0-5c64-b44d-474ec117d6f8', 4500, 'TND', 'expense', now()
from public.wallets w;
do $$ begin
  assert (select count(*) from public.wallets) = 1, 'A should see only own wallet';
  assert (select count(*) from public.profiles) = 1, 'A should see only own profile';
  assert (select count(*) from public.categories) = 64, 'A should see system categories';
end $$;

-- Category type must match transaction type.
do $$ begin
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
    select auth.uid(), id, '72cb9899-ec67-5d77-be49-99bd3b11e79e', 100, 'TND', 'expense', now() from public.wallets;
    raise exception 'FAIL: mismatched category type accepted';
  exception when check_violation then null;
  end;
end $$;

-- System categories are read-only.
do $$ declare n int; begin
  update public.categories set name = 'Hacked' where user_id is null;
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: system category updated';
  begin
    insert into public.categories (user_id, name, type) values (null, 'Fake', 'expense');
    raise exception 'FAIL: system category inserted';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- User B cannot see or touch A's rows.
select pg_temp.as_user('bbbbbbbb-0000-0000-0000-000000000002') \gset ignored_
do $$ declare n int; begin
  assert (select count(*) from public.transactions) = 0, 'FAIL: B sees A transactions';
  update public.transactions set amount_minor = 1;
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: B updated A transaction';
  delete from public.transactions;
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: B deleted A transaction';
  -- B cannot write a row owned by A.
  begin
    insert into public.wallets (user_id, name) values ('aaaaaaaa-0000-0000-0000-000000000001', 'Evil');
    raise exception 'FAIL: B inserted wallet for A';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- Custom categories: owner-only writes, invisible to others.
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001') \gset ignored_
insert into public.categories (id, user_id, name, type)
  values ('dddddddd-0000-0000-0000-000000000001', auth.uid(), 'Coffee', 'expense');
reset role;
select pg_temp.as_user('bbbbbbbb-0000-0000-0000-000000000002') \gset ignored_
do $$ declare n int; begin
  assert not exists (select 1 from public.categories where id = 'dddddddd-0000-0000-0000-000000000001'),
    'FAIL: B sees A custom category';
  update public.categories set name = 'Hacked' where id = 'dddddddd-0000-0000-0000-000000000001';
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: B updated A custom category';
  -- B cannot attach A's custom category to its own transaction.
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
    select auth.uid(), id, 'dddddddd-0000-0000-0000-000000000001', 100, 'TND', 'expense', now() from public.wallets;
    raise exception 'FAIL: B used A custom category';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- T28-T29: duplicate names, type changes and deactivation.
select pg_temp.as_user('aaaaaaaa-0000-0000-0000-000000000001') \gset ignored_
do $$ begin
  begin
    insert into public.categories (user_id, name, type) values (auth.uid(), ' coffee ', 'expense');
    raise exception 'FAIL: duplicate custom name accepted';
  exception when unique_violation then null;
  end;
  begin
    insert into public.categories (user_id, name, type) values (auth.uid(), 'FOOD', 'expense');
    raise exception 'FAIL: system name reused';
  exception when unique_violation then null;
  end;
  -- Same name with the other type is allowed.
  insert into public.categories (user_id, name, type) values (auth.uid(), 'Coffee', 'income');
  begin
    update public.categories set type = 'income' where id = 'dddddddd-0000-0000-0000-000000000001';
    raise exception 'FAIL: type change accepted';
  exception when check_violation then null;
  end;
  -- Deactivating frees the name.
  update public.categories set is_active = false where id = 'dddddddd-0000-0000-0000-000000000001';
  insert into public.categories (user_id, name, type) values (auth.uid(), 'Coffee', 'expense');
end $$;
reset role;

-- B cannot use A's wallet even with own user_id (integrity trigger).
do $$ declare a_wallet uuid; begin
  select id into a_wallet from public.wallets where user_id = 'aaaaaaaa-0000-0000-0000-000000000001';
  perform set_config('request.jwt.claim.sub', 'bbbbbbbb-0000-0000-0000-000000000002', false);
  set local role authenticated;
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
    values (auth.uid(), a_wallet, '1453d32b-bcc0-5c64-b44d-474ec117d6f8', 100, 'TND', 'expense', now());
    raise exception 'FAIL: B used A wallet';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- Anonymous clients see nothing.
set role anon;
do $$ begin
  begin
    perform count(*) from public.transactions;
    raise exception 'FAIL: anon read transactions';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- T06: one overall budget per user and month.
insert into public.budgets (user_id, amount_minor, currency, month, year)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 500000, 'TND', 12, 2026);
do $$ begin
  begin
    insert into public.budgets (user_id, amount_minor, currency, month, year)
      values ('aaaaaaaa-0000-0000-0000-000000000001', 1000, 'TND', 12, 2026);
    raise exception 'FAIL: duplicate monthly budget accepted';
  exception when unique_violation then null;
  end;
end $$;

-- updated_at is maintained by the server.
alter table public.transactions disable trigger transactions_set_updated_at;
update public.transactions set updated_at = '2000-01-01';
alter table public.transactions enable trigger transactions_set_updated_at;
update public.transactions set title = 'Lunch';
do $$ begin
  assert (select bool_and(updated_at > '2001-01-01') from public.transactions),
    'FAIL: updated_at not maintained';
end $$;

-- T60: sign-up language comes from metadata, invalid values fall back.
insert into auth.users (id, email, raw_user_meta_data) values
  ('dddddddd-0000-0000-0000-000000000004', 'd@test.local', '{"language":"ar"}'),
  ('eeeeeeee-0000-0000-0000-000000000005', 'e@test.local', '{"language":"xx"}');
do $$ begin
  assert (select language from public.profiles
          where id = 'dddddddd-0000-0000-0000-000000000004') = 'ar',
    'FAIL: sign-up language ignored';
  assert (select language from public.profiles
          where id = 'eeeeeeee-0000-0000-0000-000000000005') = 'en',
    'FAIL: invalid sign-up language accepted';
end $$;

-- T60: profiles can be updated by their owner only, never inserted.
select pg_temp.as_user('dddddddd-0000-0000-0000-000000000004') \gset ignored_
do $$ declare n int; begin
  update public.profiles set theme = 'dark', first_day_of_week = 7;
  get diagnostics n = row_count;
  assert n = 1, 'FAIL: owner could not update profile';
  begin
    insert into public.profiles (id) values ('dddddddd-0000-0000-0000-000000000004');
    raise exception 'FAIL: client inserted a profile';
  exception when insufficient_privilege or unique_violation then null;
  end;
end $$;
reset role;

-- T65: anon cannot delete accounts; a user deletes only their own account
-- and all of its rows.
set role anon;
do $$ begin
  begin
    perform public.delete_my_account();
    raise exception 'FAIL: anon called delete_my_account';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
  select 'dddddddd-0000-0000-0000-000000000004', w.id, c.id, 1500, 'TND', 'expense', now()
  from public.wallets w, public.categories c
  where w.user_id = 'dddddddd-0000-0000-0000-000000000004' and c.user_id is null and c.type = 'expense'
  limit 1;
select pg_temp.as_user('dddddddd-0000-0000-0000-000000000004') \gset ignored_
select public.delete_my_account();
reset role;
do $$ begin
  assert not exists (select 1 from auth.users where id = 'dddddddd-0000-0000-0000-000000000004'),
    'FAIL: account not deleted';
  assert not exists (select 1 from public.profiles where id = 'dddddddd-0000-0000-0000-000000000004'),
    'FAIL: profile left behind';
  assert not exists (select 1 from public.wallets where user_id = 'dddddddd-0000-0000-0000-000000000004'),
    'FAIL: wallets left behind';
  assert not exists (select 1 from public.transactions where user_id = 'dddddddd-0000-0000-0000-000000000004'),
    'FAIL: transactions left behind';
  assert exists (select 1 from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000001'),
    'FAIL: another account was deleted';
end $$;

\echo 'All RLS and integrity tests passed.'

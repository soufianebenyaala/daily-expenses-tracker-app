-- Backend tests for the default expense hierarchy
-- (migration 20261221000100_default_expense_subcategories.sql).
-- Runs after the other test files on the same throwaway database, as a
-- superuser; switches to the authenticated role per check. Every check
-- raises on failure, so a clean run means all passed.
\set ON_ERROR_STOP on

insert into auth.users (id, email) values
  ('d1d1d1d1-0000-0000-0000-000000000007', 'd1@test.local'),
  ('d2d2d2d2-0000-0000-0000-000000000008', 'd2@test.local');

create function pg_temp.as_user(uid text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', uid, false);
  execute 'set role authenticated';
end $$;

-- Ids snapshot, to prove a re-run keeps every id.
create temp table seeded as
  select id, name, parent_id from public.categories where user_id is null;
grant select on seeded to authenticated;

-- Structure and flags.
do $$
declare
  bills constant uuid := '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35';
begin
  -- 5 roots: 4 new + the reused Bills row, now "Household Bills".
  assert (select count(*) from public.categories
          where user_id is null and parent_id is null
            and name in ('Food & Groceries', 'Fast Food & Snacks', 'Drinks',
                         'Restaurants & Traditional Food', 'Household Bills')) = 5,
    'FAIL: missing root categories';
  assert (select name from public.categories where id = bills) = 'Household Bills',
    'FAIL: Bills was not reused';
  assert not exists (select 1 from public.categories
                     where user_id is null and name = 'Bills' and deleted_at is null),
    'FAIL: a second bills root exists';

  -- Every built-in row has the required flags.
  assert not exists (select 1 from public.categories
                     where user_id is null
                       and (not is_default or not is_active or deleted_at is not null)),
    'FAIL: built-in category flags';

  -- Whole default hierarchy is expense, and children match their parent type.
  assert not exists (
    with recursive tree as (
      select id, type from public.categories
      where user_id is null and parent_id is null
        and name in ('Food & Groceries', 'Fast Food & Snacks', 'Drinks',
                     'Restaurants & Traditional Food', 'Household Bills')
      union all
      select c.id, c.type from public.categories c join tree t on c.parent_id = t.id
      where c.user_id is null
    ) select 1 from tree where type <> 'expense'),
    'FAIL: non-expense row in the default hierarchy';
  assert not exists (select 1 from public.categories c
                     join public.categories p on p.id = c.parent_id
                     where c.type <> p.type or (c.user_id is null and p.user_id is not null)),
    'FAIL: parent/child mismatch';

  -- Spot checks of immediate parents, including the two "water" rows.
  assert exists (select 1 from public.categories c
                 join public.categories p on p.id = c.parent_id
                 join public.categories g on g.id = p.parent_id
                 where c.name = 'Bottled Water' and p.name = 'Water' and g.name = 'Drinks'),
    'FAIL: Drinks / Water / Bottled Water';
  assert exists (select 1 from public.categories c
                 where c.name = 'Water Bill' and c.parent_id = bills),
    'FAIL: Household Bills / Water Bill';
  assert exists (select 1 from public.categories c
                 join public.categories p on p.id = c.parent_id
                 where c.name = 'Tomato' and p.name = 'Vegetables'),
    'FAIL: Vegetables / Tomato';
  assert (select count(*) from public.categories c
          join public.categories p on p.id = c.parent_id
          where p.name = 'Dry Fruits' and c.user_id is null) = 5,
    'FAIL: Dry Fruits items';

  -- No duplicate built-in siblings.
  assert not exists (select 1 from public.categories where user_id is null
                     group by type, parent_id, lower(trim(name)) having count(*) > 1),
    'FAIL: duplicate built-in categories';
end $$;

-- Re-running the migration adds nothing and keeps ids.
\ir ../migrations/20261221000100_default_expense_subcategories.sql
do $$ begin
  assert (select count(*) from public.categories where user_id is null)
         = (select count(*) from seeded), 'FAIL: re-run added rows';
  assert not exists (select 1 from seeded s
                     left join public.categories c on c.id = s.id
                     where c.id is null or c.parent_id is distinct from s.parent_id),
    'FAIL: re-run changed ids or parents';
end $$;

-- A manual duplicate built-in category is refused.
do $$ begin
  begin
    insert into public.categories (user_id, name, type, is_default, parent_id)
      values (null, ' tomato ', 'expense', true,
              (select id from public.categories where name = 'Vegetables' and user_id is null));
    raise exception 'FAIL: duplicate built-in category accepted';
  exception when unique_violation then null;
  end;
end $$;

select pg_temp.as_user('d1d1d1d1-0000-0000-0000-000000000007') \gset ignored_

do $$
declare
  veg uuid := (select id from public.categories where name = 'Vegetables' and user_id is null);
  tomato uuid := (select id from public.categories where name = 'Tomato' and user_id is null);
  salary uuid := '72cb9899-ec67-5d77-be49-99bd3b11e79e';
  w uuid := (select id from public.wallets limit 1);
  n int;
begin
  -- Authenticated users read every default category.
  assert (select count(*) from public.categories where user_id is null)
         = (select count(*) from seeded),
    'FAIL: user cannot read all default categories';

  -- Custom subcategory under a default category, and a level below it.
  insert into public.categories (id, user_id, name, type, parent_id) values
    ('f0000000-0000-0000-0000-000000000001', auth.uid(), 'Zucchini', 'expense', veg),
    ('f0000000-0000-0000-0000-000000000002', auth.uid(), 'Organic', 'expense',
     'f0000000-0000-0000-0000-000000000001');

  -- A custom root may reuse a default item name (different parent).
  insert into public.categories (user_id, name, type) values (auth.uid(), 'Tomato', 'expense');

  -- Same name as a default sibling is refused.
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Tomato', 'expense', veg);
    raise exception 'FAIL: duplicate of a default sibling accepted';
  exception when unique_violation then null;
  end;

  -- Income child under an expense default is refused.
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Refund', 'income', veg);
    raise exception 'FAIL: income child under expense parent';
  exception when check_violation then null;
  end;

  -- Defaults cannot be changed or deleted (RLS filters them out).
  update public.categories set name = 'Hacked' where id = tomato;
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: user updated a default category';
  delete from public.categories where id = tomato;
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: user deleted a default category';
  begin
    update public.categories set parent_id = tomato where id = veg;
    get diagnostics n = row_count;
    assert n = 0, 'FAIL: user moved a default category';
  end;

  -- Transactions can use a subcategory/item; the type must match.
  insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
    values (auth.uid(), w, tomato, 1500, (select currency from public.wallets where id = w), 'expense', now());
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
      values (auth.uid(), w, tomato, 1500, (select currency from public.wallets where id = w), 'income', now());
    raise exception 'FAIL: income transaction on an expense category';
  exception when check_violation then null;
  end;
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
      values (auth.uid(), w, salary, 1500, (select currency from public.wallets where id = w), 'expense', now());
    raise exception 'FAIL: expense transaction on an income category';
  exception when check_violation then null;
  end;
end $$;

reset role;
select pg_temp.as_user('d2d2d2d2-0000-0000-0000-000000000008') \gset ignored_

do $$
declare n int;
begin
  -- Another user does not see the first user's custom subcategory...
  assert not exists (select 1 from public.categories
                     where id = 'f0000000-0000-0000-0000-000000000001'),
    'FAIL: user sees another user''s category';
  update public.categories set name = 'x' where id = 'f0000000-0000-0000-0000-000000000001';
  get diagnostics n = row_count;
  assert n = 0, 'FAIL: user changed another user''s category';
  -- ...cannot hang a category under it...
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Mine', 'expense', 'f0000000-0000-0000-0000-000000000001');
    raise exception 'FAIL: child under another user''s category';
  exception when insufficient_privilege then null;
  end;
  -- ...and can create the same custom name under the same default.
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Zucchini', 'expense',
            (select id from public.categories where name = 'Vegetables' and user_id is null));
end $$;

reset role;
\echo 'All default category tests passed.'

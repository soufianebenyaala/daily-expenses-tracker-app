-- Backend tests for hierarchical categories
-- (migration 20261221000000_category_hierarchy.sql).
-- Runs after rls_test.sql on the same throwaway database, as a superuser;
-- switches to the authenticated role per check. Every check raises on
-- failure, so a clean run means all passed.
\set ON_ERROR_STOP on

-- Fresh users so the checks do not depend on rls_test.sql rows.
insert into auth.users (id, email) values
  ('a1a1a1a1-0000-0000-0000-000000000005', 'h1@test.local'),
  ('b2b2b2b2-0000-0000-0000-000000000006', 'h2@test.local');

create function pg_temp.as_user(uid text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', uid, false);
  execute 'set role authenticated';
end $$;

-- Existing categories stay root categories with their ids (12 original
-- roots plus 4 new roots from 20261221000100; Bills was reused).
do $$ begin
  assert (select count(*) from public.categories where user_id is null and parent_id is null) = 16,
    'FAIL: unexpected number of system root categories';
  assert exists (select 1 from public.categories where id = '1453d32b-bcc0-5c64-b44d-474ec117d6f8'),
    'FAIL: Food id changed';
end $$;

-- Built-in subcategories: a system category can have a system parent
-- (seeded by migrations, never by clients).
insert into public.categories (id, user_id, name, type, is_default, parent_id)
  values ('5e5e5e5e-0000-0000-0000-000000000001', null, 'Groceries', 'expense', true,
          '1453d32b-bcc0-5c64-b44d-474ec117d6f8');

select pg_temp.as_user('a1a1a1a1-0000-0000-0000-000000000005') \gset ignored_

-- Root category, custom subcategory under a system category and nested
-- levels under the user's own categories.
insert into public.categories (id, user_id, name, type, parent_id) values
  ('e0000000-0000-0000-0000-000000000001', auth.uid(), 'Fruit', 'expense', '1453d32b-bcc0-5c64-b44d-474ec117d6f8'),
  ('e0000000-0000-0000-0000-000000000002', auth.uid(), 'Apple', 'expense', 'e0000000-0000-0000-0000-000000000001'),
  ('e0000000-0000-0000-0000-000000000003', auth.uid(), 'Granny Smith', 'expense', 'e0000000-0000-0000-0000-000000000002'),
  ('e0000000-0000-0000-0000-000000000004', auth.uid(), 'Vegetables', 'expense', '1453d32b-bcc0-5c64-b44d-474ec117d6f8'),
  ('e0000000-0000-0000-0000-000000000005', auth.uid(), 'Side jobs', 'income', null),
  ('e0000000-0000-0000-0000-000000000006', auth.uid(), 'Tutoring', 'income', 'e0000000-0000-0000-0000-000000000005');

do $$ begin
  assert (select count(*) from public.categories where user_id = auth.uid()) = 6,
    'FAIL: nested categories not created';
  -- Subcategory under a built-in subcategory.
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Bulk', 'expense', '5e5e5e5e-0000-0000-0000-000000000001');
end $$;

-- Self-parenting is refused.
do $$ begin
  begin
    update public.categories set parent_id = id where id = 'e0000000-0000-0000-0000-000000000001';
    raise exception 'FAIL: self parent accepted';
  exception when check_violation then null;
  end;
end $$;

-- Cycles are refused, also deep ones.
do $$ begin
  begin
    update public.categories set parent_id = 'e0000000-0000-0000-0000-000000000003'
      where id = 'e0000000-0000-0000-0000-000000000001';
    raise exception 'FAIL: cycle accepted';
  exception when check_violation then null;
  end;
  begin
    update public.categories set parent_id = 'e0000000-0000-0000-0000-000000000002'
      where id = 'e0000000-0000-0000-0000-000000000001';
    raise exception 'FAIL: two-level cycle accepted';
  exception when check_violation then null;
  end;
end $$;

-- Type mismatch between parent and child is refused.
do $$ begin
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Mixed', 'income', '1453d32b-bcc0-5c64-b44d-474ec117d6f8');
    raise exception 'FAIL: income child under expense parent';
  exception when check_violation then null;
  end;
  begin
    update public.categories set parent_id = 'e0000000-0000-0000-0000-000000000005'
      where id = 'e0000000-0000-0000-0000-000000000004';
    raise exception 'FAIL: moved expense under income';
  exception when check_violation then null;
  end;
end $$;

-- Moving to another valid parent works and keeps the subtree.
do $$ begin
  update public.categories set parent_id = 'e0000000-0000-0000-0000-000000000004'
    where id = 'e0000000-0000-0000-0000-000000000002';
  assert (select parent_id from public.categories where id = 'e0000000-0000-0000-0000-000000000003')
    = 'e0000000-0000-0000-0000-000000000002', 'FAIL: subtree changed on move';
  update public.categories set parent_id = 'e0000000-0000-0000-0000-000000000001'
    where id = 'e0000000-0000-0000-0000-000000000002';
  -- Back to root.
  update public.categories set parent_id = null where id = 'e0000000-0000-0000-0000-000000000004';
  update public.categories set parent_id = '1453d32b-bcc0-5c64-b44d-474ec117d6f8'
    where id = 'e0000000-0000-0000-0000-000000000004';
end $$;

-- Sibling-scoped names: the same name under different parents is fine,
-- twice under the same parent is not.
do $$ begin
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Other', 'expense', 'e0000000-0000-0000-0000-000000000001');
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Other', 'expense', 'e0000000-0000-0000-0000-000000000004');
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), ' other ', 'expense', 'e0000000-0000-0000-0000-000000000004');
    raise exception 'FAIL: duplicate sibling name accepted';
  exception when unique_violation then null;
  end;
  -- A root "Other" expense still clashes with the system one.
  begin
    insert into public.categories (user_id, name, type) values (auth.uid(), 'Other', 'expense');
    raise exception 'FAIL: system root name reused';
  exception when unique_violation then null;
  end;
end $$;

-- Users cannot write system rows, even as subcategories.
do $$ begin
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (null, 'Fake child', 'expense', '1453d32b-bcc0-5c64-b44d-474ec117d6f8');
    raise exception 'FAIL: system subcategory inserted by a client';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- Cross-user references are refused, also through the definer trigger
-- (F cannot see E's rows, and cannot attach to them by id).
select pg_temp.as_user('b2b2b2b2-0000-0000-0000-000000000006') \gset ignored_
do $$ begin
  assert not exists (select 1 from public.categories where id = 'e0000000-0000-0000-0000-000000000001'),
    'FAIL: F sees E categories';
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Stolen', 'expense', 'e0000000-0000-0000-0000-000000000001');
    raise exception 'FAIL: F used E category as parent';
  exception when insufficient_privilege then null;
  end;
  -- F can still nest under system categories.
  insert into public.categories (id, user_id, name, type, parent_id)
    values ('f0000000-0000-0000-0000-000000000001', auth.uid(), 'Fruit', 'expense',
            '1453d32b-bcc0-5c64-b44d-474ec117d6f8');
end $$;
reset role;

-- A system category cannot get a user parent.
do $$ begin
  begin
    insert into public.categories (user_id, name, type, is_default, parent_id)
      values (null, 'Bad system child', 'expense', true, 'e0000000-0000-0000-0000-000000000001');
    raise exception 'FAIL: system category under a user category';
  exception when insufficient_privilege then null;
  end;
end $$;

-- Safe deletion (tombstones): refused while subcategories, transactions or
-- budgets depend on the category; never cascades to transactions.
select pg_temp.as_user('a1a1a1a1-0000-0000-0000-000000000005') \gset ignored_
do $$ declare w uuid; begin
  select id into w from public.wallets where user_id = auth.uid();
  -- Parent with children.
  begin
    update public.categories set deleted_at = now(), is_active = false
      where id = 'e0000000-0000-0000-0000-000000000001';
    raise exception 'FAIL: deleted a category with subcategories';
  exception when check_violation then null;
  end;
  -- Leaf with a live transaction.
  insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
    values (auth.uid(), w, 'e0000000-0000-0000-0000-000000000003', 800, 'TND', 'expense', now());
  begin
    update public.categories set deleted_at = now(), is_active = false
      where id = 'e0000000-0000-0000-0000-000000000003';
    raise exception 'FAIL: deleted a category used by a transaction';
  exception when check_violation then null;
  end;
  -- Hard delete is blocked by the transaction FK and by ON DELETE RESTRICT.
  begin
    delete from public.categories where id = 'e0000000-0000-0000-0000-000000000002';
    raise exception 'FAIL: hard-deleted a parent category';
  exception when foreign_key_violation then null;
  end;
  -- Leaf with a live budget.
  insert into public.budgets (user_id, category_id, amount_minor, currency, month, year)
    values (auth.uid(), 'e0000000-0000-0000-0000-000000000004', 50000, 'TND', 12, 2026);
  begin
    update public.categories set deleted_at = now(), is_active = false
      where id = 'e0000000-0000-0000-0000-000000000004';
    raise exception 'FAIL: deleted a category used by a budget';
  exception when check_violation then null;
  end;
  -- A budget on a parent category is allowed at any level.
  insert into public.budgets (user_id, category_id, amount_minor, currency, month, year)
    values (auth.uid(), 'e0000000-0000-0000-0000-000000000001', 30000, 'TND', 12, 2026);
end $$;

-- A free leaf can be tombstoned; then nothing new can attach to it.
do $$ declare w uuid; leaf uuid; begin
  select id into w from public.wallets where user_id = auth.uid();
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Banana', 'expense', 'e0000000-0000-0000-0000-000000000001')
    returning id into leaf;
  update public.categories set deleted_at = now(), is_active = false where id = leaf;
  assert (select deleted_at is not null from public.categories where id = leaf), 'FAIL: tombstone';
  begin
    insert into public.categories (user_id, name, type, parent_id)
      values (auth.uid(), 'Plantain', 'expense', leaf);
    raise exception 'FAIL: child under deleted parent';
  exception when check_violation then null;
  end;
  begin
    insert into public.transactions (user_id, wallet_id, category_id, amount_minor, currency, type, occurred_at)
      values (auth.uid(), w, leaf, 100, 'TND', 'expense', now());
    raise exception 'FAIL: transaction on deleted category';
  exception when check_violation then null;
  end;
  -- A tombstone frees the sibling name.
  insert into public.categories (user_id, name, type, parent_id)
    values (auth.uid(), 'Banana', 'expense', 'e0000000-0000-0000-0000-000000000001');
  -- Restoring (another device still used it) is allowed.
  update public.categories set deleted_at = null, is_active = false where id = leaf;
end $$;
reset role;

-- Account deletion still removes nested categories (RESTRICT between
-- categories of the same user does not block the cascade).
select pg_temp.as_user('b2b2b2b2-0000-0000-0000-000000000006') \gset ignored_
insert into public.categories (user_id, name, type, parent_id)
  values (auth.uid(), 'Apple', 'expense', 'f0000000-0000-0000-0000-000000000001');
select public.delete_my_account();
reset role;
do $$ begin
  assert not exists (select 1 from public.categories
                     where user_id = 'b2b2b2b2-0000-0000-0000-000000000006'),
    'FAIL: nested categories left behind';
end $$;

\echo 'All category hierarchy tests passed.'

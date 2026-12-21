-- Read-only: shows the built-in category hierarchy as an indented tree and
-- runs the integrity checks for it. Safe to run in the Supabase SQL Editor.

-- 1. Tree (system categories only).
with recursive tree as (
  select id, name, type, parent_id, 0 as depth, name::text as sort_path
  from public.categories
  where user_id is null and parent_id is null and deleted_at is null
  union all
  select c.id, c.name, c.type, c.parent_id, t.depth + 1,
         t.sort_path || ' / ' || c.name
  from public.categories c
  join tree t on c.parent_id = t.id
  where c.user_id is null and c.deleted_at is null
)
select repeat('    ', depth) || name as category, type
from tree
order by sort_path;

-- 2. Checks: every value should be 0 (or true where named so).
select
  (select count(*) from public.categories
    where user_id is null and (not is_default or not is_active))        as built_in_bad_flags,
  (select count(*) from public.categories c
     join public.categories p on p.id = c.parent_id
    where c.type <> p.type)                                             as parent_type_mismatch,
  (select count(*) from public.categories c
     join public.categories p on p.id = c.parent_id
    where c.user_id is null and p.user_id is not null)                  as system_under_user_parent,
  (select count(*) from (
     select 1 from public.categories where user_id is null and deleted_at is null
     group by type, parent_id, lower(trim(name)) having count(*) > 1) d) as duplicate_built_ins,
  (select count(*) from public.transactions t
     join public.categories c on c.id = t.category_id
    where c.type <> t.type)                                             as transactions_type_mismatch,
  (select count(*) from public.transactions t
     left join public.categories c on c.id = t.category_id
    where c.id is null)                                                 as transactions_orphaned,
  (select relrowsecurity from pg_class
    where oid = 'public.categories'::regclass)                          as rls_enabled_true;

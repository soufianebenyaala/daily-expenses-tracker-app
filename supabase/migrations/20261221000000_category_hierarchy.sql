-- Hierarchical categories (subcategories with unlimited nesting).
--
-- Additive and non-destructive: no row is deleted or rewritten, ids and
-- transaction/budget references are unchanged. Every existing category
-- becomes a root category (parent_id is null).
--
-- * parent_id: self reference. ON DELETE RESTRICT, so a parent can never be
--   hard-deleted while it still has children.
-- * deleted_at: tombstone, like transactions and budgets. Clients never
--   hard-delete categories; a tombstone syncs to every device through the
--   normal incremental pull. A category can only be tombstoned when no live
--   subcategory, transaction or budget depends on it.
-- * Rules enforced here (not relying on the client):
--   - a category cannot be its own parent and the hierarchy has no cycles;
--   - parent and child have the same type (income / expense);
--   - a system category (user_id null) can only have a system parent;
--   - a user category can have a system parent or one of the same user's
--     categories, never another user's category;
--   - a live category cannot sit under a deleted parent.
-- * The duplicate-name policy (T26) is now scoped to siblings: active names
--   are unique per user, type and parent (Food / Other and Transport / Other
--   can coexist), still ignoring case and surrounding spaces.
--
-- RLS: the existing policies already limit reads to system + own rows and
-- writes to own rows (user_id = auth.uid()). Parent ownership is checked by
-- the security-definer trigger below, which sees the real owner of the
-- parent row instead of an RLS-filtered view. No policy change is needed.


-- ---------------------------------------------------------------------------
-- Columns, constraint and indexes
-- ---------------------------------------------------------------------------

alter table public.categories
  add column if not exists parent_id uuid
    references public.categories(id) on delete restrict,
  add column if not exists deleted_at timestamptz;

alter table public.categories
  add constraint categories_not_own_parent
    check (parent_id is null or parent_id <> id);

-- Children lookups (tree building, descendant queries, FK checks).
create index if not exists categories_parent_idx
  on public.categories (parent_id);

-- Sibling-scoped duplicate policy. Created before the old index is dropped;
-- every row that satisfied the old (stricter) index satisfies this one.
create unique index if not exists categories_unique_active_sibling_name
  on public.categories (
    user_id,
    type,
    coalesce(parent_id, '00000000-0000-0000-0000-000000000000'::uuid),
    lower(trim(name))
  )
  where is_active and deleted_at is null and user_id is not null;

drop index if exists public.categories_unique_active_name;


-- ---------------------------------------------------------------------------
-- Hierarchy rules
-- ---------------------------------------------------------------------------

create or replace function public.check_category_hierarchy()
returns trigger
language plpgsql
-- Definer rights so the lookups see the real owner of the parent row and
-- every dependent row, instead of an RLS-filtered view.
security definer
set search_path = ''
as $$
declare
  p_user uuid;
  p_type text;
  p_deleted timestamptz;
begin
  -- Tombstoning: only when nothing live depends on the category.
  if new.deleted_at is not null
     and (tg_op = 'INSERT' or old.deleted_at is null) then
    if exists (select 1 from public.categories c
               where c.parent_id = new.id and c.deleted_at is null) then
      raise exception 'category has subcategories' using errcode = '23514';
    end if;
    if exists (select 1 from public.transactions t
               where t.category_id = new.id and t.deleted_at is null) then
      raise exception 'category is used by transactions' using errcode = '23514';
    end if;
    if exists (select 1 from public.budgets b
               where b.category_id = new.id and b.deleted_at is null) then
      raise exception 'category is used by budgets' using errcode = '23514';
    end if;
  end if;

  if new.parent_id is null then
    return new;
  end if;

  if new.parent_id = new.id then
    raise exception 'a category cannot be its own parent' using errcode = '23514';
  end if;

  select user_id, type, deleted_at into p_user, p_type, p_deleted
    from public.categories where id = new.parent_id;
  if not found then
    raise exception 'parent category not found' using errcode = '23503';
  end if;
  -- System parent: allowed for everyone. User parent: same owner only
  -- (this also stops system categories from having a user parent).
  if p_user is not null and p_user is distinct from new.user_id then
    raise exception 'parent category belongs to another user'
      using errcode = '42501';
  end if;
  if p_type <> new.type then
    raise exception 'parent and child categories must have the same type'
      using errcode = '23514';
  end if;
  if p_deleted is not null and new.deleted_at is null then
    raise exception 'parent category was deleted' using errcode = '23514';
  end if;

  -- Cycle check, only when the parent link is new or changed. Serialized
  -- per owner so two concurrent moves cannot each pass and form a cycle.
  if tg_op = 'INSERT' or new.parent_id is distinct from old.parent_id then
    perform pg_advisory_xact_lock(
      hashtextextended('categories:' || coalesce(new.user_id::text, 'system'), 0)
    );
    if exists (
      with recursive ancestors(id, parent_id) as (
        select c.id, c.parent_id from public.categories c
        where c.id = new.parent_id
        union
        select c.id, c.parent_id from public.categories c
        join ancestors a on c.id = a.parent_id
      )
      select 1 from ancestors where id = new.id
    ) then
      raise exception 'category hierarchy cannot contain a cycle'
        using errcode = '23514';
    end if;
  end if;
  return new;
end;
$$;

revoke execute on function public.check_category_hierarchy() from public, anon, authenticated;

create trigger categories_hierarchy
  before insert or update of parent_id, type, user_id, deleted_at
  on public.categories
  for each row execute function public.check_category_hierarchy();


-- ---------------------------------------------------------------------------
-- Duplicate-name rule against system categories, now per parent
-- ---------------------------------------------------------------------------

create or replace function public.check_category_rules()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.type <> old.type then
    raise exception 'category type cannot change' using errcode = '23514';
  end if;
  if new.user_id is not null and new.is_active and new.deleted_at is null
     and exists (
    select 1 from public.categories c
    where c.user_id is null
      and c.is_active
      and c.deleted_at is null
      and c.type = new.type
      and c.parent_id is not distinct from new.parent_id
      and lower(trim(c.name)) = lower(trim(new.name))
  ) then
    raise exception 'a default category with this name already exists'
      using errcode = '23505';
  end if;
  return new;
end;
$$;

revoke execute on function public.check_category_rules() from public, anon, authenticated;

drop trigger if exists categories_rules on public.categories;
create trigger categories_rules
  before insert or update of name, type, is_active, user_id, parent_id, deleted_at
  on public.categories
  for each row execute function public.check_category_rules();


-- ---------------------------------------------------------------------------
-- New transactions and budgets cannot target a deleted category
-- ---------------------------------------------------------------------------
-- Existing rows that already point at a category keep working (the check
-- only runs when the category reference itself changes).

create or replace function public.check_category_not_deleted()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.category_id is not null
     and (tg_op = 'INSERT' or new.category_id is distinct from old.category_id)
     and new.deleted_at is null
     and exists (select 1 from public.categories c
                 where c.id = new.category_id and c.deleted_at is not null) then
    raise exception 'category was deleted' using errcode = '23514';
  end if;
  return new;
end;
$$;

revoke execute on function public.check_category_not_deleted() from public, anon, authenticated;

create trigger transactions_category_not_deleted
  before insert or update of category_id on public.transactions
  for each row execute function public.check_category_not_deleted();

create trigger budgets_category_not_deleted
  before insert or update of category_id on public.budgets
  for each row execute function public.check_category_not_deleted();

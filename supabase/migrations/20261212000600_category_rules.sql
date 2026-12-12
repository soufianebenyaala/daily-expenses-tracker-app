-- T28-T29: custom category rules enforced by the database.
--
-- * Duplicate naming policy: within one user and one type, active category
--   names are unique ignoring case and surrounding spaces, including the
--   shared system names (a user cannot create a second "Food" expense
--   category). Inactive categories do not block a name.
-- * Categories are never deleted by clients once used: the FK from
--   transactions already blocks deleting referenced rows; clients
--   deactivate instead (is_active = false).
-- * Clients cannot change a category's type after creation, because
--   existing transactions depend on it.

create unique index categories_unique_active_name
  on public.categories (user_id, type, lower(trim(name)))
  where is_active and user_id is not null;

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
  if new.user_id is not null and new.is_active and exists (
    select 1 from public.categories c
    where c.user_id is null
      and c.is_active
      and c.type = new.type
      and lower(trim(c.name)) = lower(trim(new.name))
  ) then
    raise exception 'a default category with this name already exists'
      using errcode = '23505';
  end if;
  return new;
end;
$$;

revoke execute on function public.check_category_rules() from public, anon, authenticated;

create trigger categories_rules
  before insert or update of name, type, is_active, user_id
  on public.categories
  for each row execute function public.check_category_rules();

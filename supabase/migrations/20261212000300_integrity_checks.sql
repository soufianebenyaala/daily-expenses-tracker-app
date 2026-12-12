-- T09: server-side integrity checks (spec 4.3 "Important", checklist 12.6).
-- A transaction's wallet and category must belong to its owner (or be a
-- shared system category), the category type must match the transaction
-- type, and the currency must match the wallet. Budgets may only target the
-- owner's or system expense categories. Not relying on client validation.
-- Clients cannot call these functions directly; they only run as triggers.

create or replace function public.check_transaction_integrity()
returns trigger
language plpgsql
-- Definer rights so the lookups see the real owner of the referenced rows
-- instead of an RLS-filtered view (which would hide other users' rows).
security definer
set search_path = ''
as $$
declare
  w_user uuid;
  w_currency text;
  c_user uuid;
  c_type text;
begin
  select user_id, currency into w_user, w_currency
    from public.wallets where id = new.wallet_id;
  if w_user is distinct from new.user_id then
    raise exception 'wallet does not belong to the transaction owner'
      using errcode = '42501';
  end if;
  if w_currency <> new.currency then
    raise exception 'transaction currency must match wallet currency'
      using errcode = '23514';
  end if;

  select user_id, type into c_user, c_type
    from public.categories where id = new.category_id;
  if c_user is not null and c_user <> new.user_id then
    raise exception 'category does not belong to the transaction owner'
      using errcode = '42501';
  end if;
  if c_type is distinct from new.type then
    raise exception 'category type must match transaction type'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger transactions_integrity
  before insert or update of user_id, wallet_id, category_id, type, currency
  on public.transactions
  for each row execute function public.check_transaction_integrity();

create or replace function public.check_budget_integrity()
returns trigger
language plpgsql
-- Definer rights so the lookups see the real owner of the referenced rows
-- instead of an RLS-filtered view (which would hide other users' rows).
security definer
set search_path = ''
as $$
declare
  c_user uuid;
  c_type text;
begin
  if new.category_id is null then
    return new;
  end if;
  select user_id, type into c_user, c_type
    from public.categories where id = new.category_id;
  if c_user is not null and c_user <> new.user_id then
    raise exception 'category does not belong to the budget owner'
      using errcode = '42501';
  end if;
  if c_type <> 'expense' then
    raise exception 'budgets can only target expense categories'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger budgets_integrity
  before insert or update of user_id, category_id
  on public.budgets
  for each row execute function public.check_budget_integrity();

revoke execute on function public.check_transaction_integrity() from public, anon, authenticated;
revoke execute on function public.check_budget_integrity() from public, anon, authenticated;

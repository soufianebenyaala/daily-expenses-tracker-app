-- T60 / T65: preferences at sign-up and self-service account deletion.
--
-- * handle_new_user() takes the app language chosen on the device from the
--   sign-up metadata ({"language": "fr"}), so a new account starts in the
--   language the person is already using. Anything else falls back to 'en'.
--   The profile row stays the single source of truth afterwards.
-- * delete_my_account() deletes the caller's auth user. Every user-owned
--   table references auth.users with ON DELETE CASCADE, so the profile,
--   wallets, categories, transactions and budgets go with it in the same
--   statement. It only ever acts on auth.uid(); anon cannot call it.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  lang text := new.raw_user_meta_data ->> 'language';
begin
  if lang is null or lang not in ('en', 'fr', 'ar') then
    lang := 'en';
  end if;

  insert into public.profiles (id, language) values (new.id, lang)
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

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

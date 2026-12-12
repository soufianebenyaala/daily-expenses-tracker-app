-- T07: create exactly one profile for every new Auth user.
--
-- Runs as SECURITY DEFINER with an empty search_path, so every object is
-- schema-qualified and cannot be hijacked by a malicious search_path.
-- If this trigger fails, the auth.users insert fails with it and sign-up is
-- rolled back; no user is left without a profile (tested in
-- supabase/tests/rls_test.sql). ON CONFLICT keeps it idempotent.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id)
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

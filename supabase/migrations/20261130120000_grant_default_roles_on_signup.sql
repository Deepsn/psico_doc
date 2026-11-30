-- Accounts created through Google sign-in get the app's standard permissions,
-- so a new user lands on the dashboard instead of "Acesso negado".
-- Assumes public.roles (id uuid references auth.users, permissions text[]),
-- the table AuthController reads. Existing rows are left untouched.

create or replace function public.grant_default_roles()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.roles (id, permissions)
  values (new.id, array['dashboard', 'reports', 'templates', 'settings'])
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke execute on function public.grant_default_roles()
  from public, anon, authenticated;

create trigger on_auth_user_created_grant_roles
  after insert on auth.users
  for each row execute function public.grant_default_roles();

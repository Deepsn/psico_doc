-- Optional cloud copy of the patient registry and agenda. The app keeps the
-- data on the device and syncs it only when the user turns sync on.
-- Records are never hard-deleted by the app: `deleted_at` marks a tombstone
-- (with notes cleared) so the deletion reaches the user's other devices.
-- `updated_at` comes from the device and decides which edit wins.

create table public.patients (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 200),
  notes text not null default '' check (char_length(notes) <= 10000),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  primary key (user_id, name)
);

create table public.appointments (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  id text not null check (char_length(id) between 1 and 64),
  patient text not null check (char_length(patient) between 1 and 200),
  start timestamptz not null,
  duration_minutes integer not null check (duration_minutes between 1 and 1440),
  status text not null
    check (status in ('scheduled', 'completed', 'missed', 'canceled')),
  notes text not null default '' check (char_length(notes) <= 10000),
  updated_at timestamptz not null,
  deleted_at timestamptz,
  primary key (user_id, id)
);

alter table public.patients enable row level security;
alter table public.appointments enable row level security;

revoke all on table public.patients, public.appointments from anon, authenticated;
grant select, insert, update on table public.patients, public.appointments
  to authenticated;

create policy "Owners can read their patients"
  on public.patients for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Owners can add patients"
  on public.patients for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Owners can update their patients"
  on public.patients for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Owners can read their appointments"
  on public.appointments for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Owners can add appointments"
  on public.appointments for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Owners can update their appointments"
  on public.appointments for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Uploads are plain upserts, so a delayed upload of an older edit could
-- overwrite a newer one from another device. Skipping updates that carry an
-- older `updated_at` keeps the newest edit on the server too.
create function public.keep_newest_edit()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.updated_at < old.updated_at then
    return null;
  end if;
  return new;
end;
$$;

revoke execute on function public.keep_newest_edit() from public, anon, authenticated;

create trigger patients_keep_newest_edit
  before update on public.patients
  for each row execute function public.keep_newest_edit();

create trigger appointments_keep_newest_edit
  before update on public.appointments
  for each row execute function public.keep_newest_edit();

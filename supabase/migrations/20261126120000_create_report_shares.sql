create extension if not exists pgcrypto with schema extensions;

-- One row per link a psychologist sends to a patient. `content` is a snapshot
-- of the analysis result only (summary, key points, symptoms, themes): the
-- report text and structured data never leave the device through a share.
create table public.report_shares (
  token text primary key
    default translate(encode(extensions.gen_random_bytes(18), 'base64'), '+/', '-_'),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  report_id text not null,
  content jsonb not null check (jsonb_typeof(content) = 'object'),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  -- The app offers up to 90 days; one extra day absorbs client clock skew.
  constraint report_shares_expiry_check check (
    expires_at > created_at
    and expires_at <= created_at + interval '91 days'
  )
);

create index report_shares_user_id_report_id_idx
  on public.report_shares (user_id, report_id);

alter table public.report_shares enable row level security;

revoke all on table public.report_shares from anon, authenticated;
grant select, delete on table public.report_shares to authenticated;
grant insert (report_id, content, expires_at)
  on table public.report_shares to authenticated;
grant select (content, created_at, expires_at)
  on table public.report_shares to anon;

create policy "Owners can read their shares"
  on public.report_shares for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Owners can create shares"
  on public.report_shares for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Owners can revoke shares"
  on public.report_shares for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- The public page sends the token from the link in an `x-share-token` header,
-- so an anonymous visitor can only ever read the one active share they hold
-- the token for, and never list other shares.
create policy "Link holders can read an active share"
  on public.report_shares for select
  to anon
  using (
    token = (
      select nullif(current_setting('request.headers', true), '')::json
        ->> 'x-share-token'
    )
    and expires_at > now()
  );

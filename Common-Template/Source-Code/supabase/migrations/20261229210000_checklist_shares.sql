create table if not exists public.checklist_shares (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  shared_with_email text not null
    check (
      char_length(btrim(shared_with_email)) between 3 and 254
      and shared_with_email = lower(btrim(shared_with_email))
    ),
  shared_with_user_id uuid references public.profiles (id) on delete cascade,
  permission text not null default 'viewer'
    check (permission in ('viewer', 'editor')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (trip_id, shared_with_email)
);

create index if not exists checklist_shares_trip_idx
  on public.checklist_shares (trip_id);

create index if not exists checklist_shares_email_idx
  on public.checklist_shares (shared_with_email);

drop trigger if exists checklist_shares_set_updated_at on public.checklist_shares;
create trigger checklist_shares_set_updated_at
  before update on public.checklist_shares
  for each row execute function public.set_packwise_updated_at();

alter table public.checklist_shares enable row level security;

create policy "Owners can manage their checklist shares"
  on public.checklist_shares for all to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

create policy "Recipients can view their checklist shares"
  on public.checklist_shares for select to authenticated
  using (
    (select auth.uid()) = shared_with_user_id
    or shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
  );

create policy "Shared users can view shared trips"
  on public.trips for select to authenticated
  using (
    exists (
      select 1
      from public.checklist_shares s
      where s.trip_id = trips.id
        and (
          s.shared_with_user_id = (select auth.uid())
          or s.shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
        )
    )
  );

create policy "Shared users can view shared checklist items"
  on public.checklists for select to authenticated
  using (
    exists (
      select 1
      from public.checklist_shares s
      where s.trip_id = checklists.trip_id
        and (
          s.shared_with_user_id = (select auth.uid())
          or s.shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
        )
    )
  );

create policy "Shared editors can update shared checklist items"
  on public.checklists for update to authenticated
  using (
    exists (
      select 1
      from public.checklist_shares s
      where s.trip_id = checklists.trip_id
        and s.permission = 'editor'
        and (
          s.shared_with_user_id = (select auth.uid())
          or s.shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
        )
    )
  )
  with check (
    exists (
      select 1
      from public.checklist_shares s
      where s.trip_id = checklists.trip_id
        and s.permission = 'editor'
        and (
          s.shared_with_user_id = (select auth.uid())
          or s.shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
        )
    )
  );

create policy "Shared editors can delete shared checklist items"
  on public.checklists for delete to authenticated
  using (
    exists (
      select 1
      from public.checklist_shares s
      where s.trip_id = checklists.trip_id
        and s.permission = 'editor'
        and (
          s.shared_with_user_id = (select auth.uid())
          or s.shared_with_email = lower(coalesce((select auth.jwt()) ->> 'email', ''))
        )
    )
  );

revoke all on table public.checklist_shares from anon, authenticated;
grant select, insert, update, delete
  on public.checklist_shares to authenticated;

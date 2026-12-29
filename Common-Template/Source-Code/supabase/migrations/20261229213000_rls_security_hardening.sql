-- Ensure RLS is enabled and forced on all private PackWise tables.
alter table public.profiles enable row level security;
alter table public.profiles force row level security;

alter table public.trips enable row level security;
alter table public.trips force row level security;

alter table public.gear_items enable row level security;
alter table public.gear_items force row level security;

alter table public.checklists enable row level security;
alter table public.checklists force row level security;

alter table public.custom_gear_categories enable row level security;
alter table public.custom_gear_categories force row level security;

alter table public.checklist_templates enable row level security;
alter table public.checklist_templates force row level security;

alter table public.checklist_template_items enable row level security;
alter table public.checklist_template_items force row level security;

alter table public.checklist_shares enable row level security;
alter table public.checklist_shares force row level security;

-- Explicitly block unauthenticated/public access to private tables.
revoke all on table
  public.profiles,
  public.trips,
  public.gear_items,
  public.checklists,
  public.custom_gear_categories,
  public.checklist_templates,
  public.checklist_template_items,
  public.checklist_shares
  from public, anon;

-- Tighten share creation so users can only share trips they actually own.
drop policy if exists "Owners can manage their checklist shares"
  on public.checklist_shares;

create policy "Owners can manage their checklist shares"
  on public.checklist_shares for all to authenticated
  using ((select auth.uid()) = owner_id)
  with check (
    (select auth.uid()) = owner_id
    and exists (
      select 1
      from public.trips t
      where t.id = checklist_shares.trip_id
        and t.user_id = (select auth.uid())
    )
  );

-- Allow collaborators with editor permission to add new items to shared checklists.
drop policy if exists "Shared editors can insert shared checklist items"
  on public.checklists;

create policy "Shared editors can insert shared checklist items"
  on public.checklists for insert to authenticated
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

-- Index to keep share ownership RLS lookups fast.
create index if not exists checklist_shares_owner_trip_idx
  on public.checklist_shares (owner_id, trip_id);

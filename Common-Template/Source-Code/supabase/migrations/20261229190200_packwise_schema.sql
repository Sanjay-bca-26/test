create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_display_name_length
    check (char_length(display_name) <= 100)
);

create table public.categories (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  name text not null unique,
  icon_key text not null,
  sort_order integer not null default 0
);

insert into public.categories (slug, name, icon_key, sort_order)
values
  ('clothing', 'Clothing', 'checkroom', 1),
  ('toiletries', 'Toiletries', 'spa', 2),
  ('tech', 'Tech', 'devices', 3),
  ('essentials', 'Essentials', 'checklist', 4)
on conflict (slug) do nothing;

create table public.trips (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  destination text not null default '',
  starts_on date,
  ends_on date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint trips_date_range check (
    starts_on is null or ends_on is null or ends_on >= starts_on
  ),
  unique (id, user_id)
);

create table public.gear_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  category_slug text references public.categories (slug) on delete set null,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  notes text not null default '',
  is_essential boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, user_id)
);

create table public.checklists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  trip_id uuid not null,
  gear_item_id uuid,
  item_name text not null check (char_length(btrim(item_name)) between 1 and 120),
  is_packed boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  constraint checklists_trip_owner
    foreign key (trip_id, user_id)
    references public.trips (id, user_id)
    on delete cascade,
  constraint checklists_gear_owner
    foreign key (gear_item_id, user_id)
    references public.gear_items (id, user_id)
    on delete cascade
);

create index trips_user_created_at_idx
  on public.trips (user_id, created_at desc);
create index gear_items_user_category_idx
  on public.gear_items (user_id, category_slug);
create index checklists_user_trip_idx
  on public.checklists (user_id, trip_id, sort_order);

create function public.handle_new_packwise_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    left(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), 100)
  );
  return new;
end;
$$;

revoke all on function public.handle_new_packwise_user()
  from public, anon, authenticated;

create trigger on_packwise_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_packwise_user();

create function public.set_packwise_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke all on function public.set_packwise_updated_at()
  from public, anon, authenticated;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_packwise_updated_at();
create trigger trips_set_updated_at
  before update on public.trips
  for each row execute function public.set_packwise_updated_at();
create trigger gear_items_set_updated_at
  before update on public.gear_items
  for each row execute function public.set_packwise_updated_at();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.trips enable row level security;
alter table public.gear_items enable row level security;
alter table public.checklists enable row level security;

create policy "Users can read their own profile"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);
create policy "Users can create their own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);
create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy "Authenticated users can read categories"
  on public.categories for select to authenticated
  using (true);

create policy "Users can manage their own trips"
  on public.trips for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "Users can manage their own gear"
  on public.gear_items for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "Users can manage their own checklists"
  on public.checklists for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

grant usage on schema public to authenticated;
revoke all on table
  public.profiles,
  public.categories,
  public.trips,
  public.gear_items,
  public.checklists
  from anon, authenticated;

grant select, insert, update on public.profiles to authenticated;
grant select on public.categories to authenticated;
grant select, insert, update, delete
  on public.trips, public.gear_items, public.checklists
  to authenticated;

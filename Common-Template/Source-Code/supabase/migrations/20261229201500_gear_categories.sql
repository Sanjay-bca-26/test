update public.categories
set name = 'Electronics', icon_key = 'electronics', sort_order = 3
where slug = 'tech';

update public.categories
set sort_order = 4
where slug = 'toiletries';

update public.categories
set sort_order = 7
where slug = 'essentials';

insert into public.categories (slug, name, icon_key, sort_order)
values
  ('footwear', 'Footwear', 'footwear', 2),
  ('documents', 'Documents', 'documents', 5),
  ('accessories', 'Accessories', 'accessories', 6)
on conflict (slug) do update
set name = excluded.name,
    icon_key = excluded.icon_key,
    sort_order = excluded.sort_order;

create table public.custom_gear_categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null
    check (char_length(btrim(name)) between 1 and 60),
  icon_key text not null
    check (
      icon_key in (
        'clothing',
        'footwear',
        'electronics',
        'toiletries',
        'documents',
        'accessories',
        'custom'
      )
    ),
  created_at timestamptz not null default now()
);

create unique index custom_gear_categories_user_name_idx
  on public.custom_gear_categories (user_id, lower(name));

alter table public.custom_gear_categories enable row level security;

create policy "Users can read their own custom gear categories"
  on public.custom_gear_categories for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "Users can create their own custom gear categories"
  on public.custom_gear_categories for insert to authenticated
  with check ((select auth.uid()) = user_id);

revoke all on table public.custom_gear_categories from anon, authenticated;
grant select, insert on public.custom_gear_categories to authenticated;

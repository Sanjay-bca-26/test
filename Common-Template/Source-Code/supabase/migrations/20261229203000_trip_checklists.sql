alter table public.checklists
  add column if not exists quantity integer not null default 1
    check (quantity >= 1 and quantity <= 999),
  add column if not exists notes text not null default ''
    check (char_length(notes) <= 500),
  add column if not exists category_slug text
    references public.categories (slug) on delete set null,
  add column if not exists custom_category_id uuid;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'checklists_custom_category_owner_fkey'
      and conrelid = 'public.checklists'::regclass
  ) then
    alter table public.checklists
      add constraint checklists_custom_category_owner_fkey
      foreign key (custom_category_id, user_id)
      references public.custom_gear_categories (id, user_id);
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'checklists_single_category_check'
      and conrelid = 'public.checklists'::regclass
  ) then
    alter table public.checklists
      add constraint checklists_single_category_check
      check (category_slug is null or custom_category_id is null);
  end if;
end
$$;

create index if not exists checklists_trip_category_idx
  on public.checklists (trip_id, category_slug);

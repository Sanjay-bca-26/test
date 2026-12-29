create table if not exists public.checklist_templates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  description text not null default '' check (char_length(description) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, user_id)
);

create table if not exists public.checklist_template_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  template_id uuid not null,
  item_name text not null check (char_length(btrim(item_name)) between 1 and 120),
  quantity integer not null default 1 check (quantity >= 1 and quantity <= 999),
  notes text not null default '' check (char_length(notes) <= 500),
  category_slug text references public.categories (slug) on delete set null,
  custom_category_id uuid,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  constraint checklist_template_items_template_owner_fkey
    foreign key (template_id, user_id)
    references public.checklist_templates (id, user_id)
    on delete cascade,
  constraint checklist_template_items_custom_category_owner_fkey
    foreign key (custom_category_id, user_id)
    references public.custom_gear_categories (id, user_id),
  constraint checklist_template_items_single_category_check
    check (category_slug is null or custom_category_id is null)
);

create index if not exists checklist_templates_user_updated_at_idx
  on public.checklist_templates (user_id, updated_at desc);

create index if not exists checklist_template_items_template_idx
  on public.checklist_template_items (template_id, sort_order);

drop trigger if exists checklist_templates_set_updated_at on public.checklist_templates;
create trigger checklist_templates_set_updated_at
  before update on public.checklist_templates
  for each row execute function public.set_packwise_updated_at();

alter table public.checklist_templates enable row level security;
alter table public.checklist_template_items enable row level security;

create policy "Users can manage their own checklist templates"
  on public.checklist_templates for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can manage their own checklist template items"
  on public.checklist_template_items for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on table
  public.checklist_templates,
  public.checklist_template_items
  from anon, authenticated;

grant select, insert, update, delete
  on public.checklist_templates, public.checklist_template_items
  to authenticated;

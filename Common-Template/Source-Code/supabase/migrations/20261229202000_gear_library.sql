alter table public.custom_gear_categories
  add constraint custom_gear_categories_id_user_key unique (id, user_id);

alter table public.gear_items
  add column custom_category_id uuid;

alter table public.gear_items
  add constraint gear_items_custom_category_owner_fkey
  foreign key (custom_category_id, user_id)
  references public.custom_gear_categories (id, user_id);

alter table public.gear_items
  add constraint gear_items_single_category_check
  check (category_slug is null or custom_category_id is null);

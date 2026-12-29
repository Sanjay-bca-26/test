create or replace function public.packwise_dashboard_summary()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'total_trips', (select count(*) from public.trips),
    'total_items', (select count(*) from public.checklists),
    'packed_items', (
      select count(*) from public.checklists where is_packed
    )
  );
$$;

revoke all on function public.packwise_dashboard_summary()
  from public, anon;
grant execute on function public.packwise_dashboard_summary()
  to authenticated;

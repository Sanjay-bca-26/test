alter table public.trips
  add column if not exists trip_type text not null default 'other';

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'trips_trip_type_check'
      and conrelid = 'public.trips'::regclass
  ) then
    alter table public.trips
      add constraint trips_trip_type_check
      check (
        trip_type in (
          'trekking',
          'beach',
          'business',
          'camping',
          'family_vacation',
          'road_trip',
          'other'
        )
      );
  end if;
end
$$;

-- =============================================================================
-- VIZO — Availability (start of Phase 3)
-- A photographer works alone or with a team. Each photographer in the team
-- takes one booking a day, so a day's capacity equals the team size. A day
-- becomes fully booked when every photographer in the team is booked.
-- Photographers can also close days themselves; clients see a closed day only
-- as "unavailable", never the reason.
-- =============================================================================

alter table public.photographer_profiles
  add column team_size smallint not null default 1
    check (team_size between 1 and 50),
  add column specialty_category_id smallint
    references public.categories (id) on delete set null;

comment on column public.photographer_profiles.team_size is
  'Number of photographers (1 = works alone). Equals the number of bookings accepted per day.';
comment on column public.photographer_profiles.specialty_category_id is
  'Main specialty shown as a badge on the profile. Packages may still be in any category.';

grant update (team_size, specialty_category_id)
  on public.photographer_profiles to authenticated;

-- -----------------------------------------------------------------------------
-- Days a photographer has closed. Private to the photographer.
-- -----------------------------------------------------------------------------
create table public.photographer_closed_days (
  photographer_id  uuid not null references public.photographer_profiles (id) on delete cascade,
  day              date not null,
  created_at       timestamptz not null default now(),
  primary key (photographer_id, day)
);

revoke all on public.photographer_closed_days from anon;
grant select, insert, delete on public.photographer_closed_days to authenticated;

alter table public.photographer_closed_days enable row level security;

create policy "closed_days: owner reads"
  on public.photographer_closed_days for select to authenticated
  using (photographer_id = (select auth.uid()));
create policy "closed_days: owner adds"
  on public.photographer_closed_days for insert to authenticated
  with check (photographer_id = (select auth.uid()));
create policy "closed_days: owner removes"
  on public.photographer_closed_days for delete to authenticated
  using (photographer_id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Availability per day, for at most 63 days from p_from.
--   capacity  = team size
--   available = photographers still free that day
--   closed    = true only for the photographer's own view
-- Others see a closed day, or one beyond the booking window, as 0 available.
-- Bookings are subtracted here once the bookings table exists (Phase 3).
-- -----------------------------------------------------------------------------
create or replace function public.photographer_availability(
  p_photographer_id uuid,
  p_from date,
  p_to date
)
returns table (day date, capacity integer, available integer, closed boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with p as (
    select pp.id,
           pp.team_size::integer as cap,
           pp.max_advance_days,
           pp.id = (select auth.uid()) as is_owner
    from public.photographer_profiles pp
    where pp.id = p_photographer_id
      and (select public.can_view_photographer(pp.id))
  ),
  days as (
    select g::date as d
    from generate_series(
      p_from::timestamp,
      least(p_to, p_from + 62)::timestamp,
      interval '1 day'
    ) as g
  )
  select days.d,
         p.cap,
         case
           when not p.is_owner
                and (cd.day is not null or days.d > current_date + p.max_advance_days)
             then 0
           else p.cap
         end,
         p.is_owner and cd.day is not null
  from p
  cross join days
  left join public.photographer_closed_days cd
    on cd.photographer_id = p.id and cd.day = days.d
  order by days.d;
$$;

revoke all on function public.photographer_availability(uuid, date, date) from public;
grant execute on function public.photographer_availability(uuid, date, date)
  to anon, authenticated, service_role;

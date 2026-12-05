-- =============================================================================
-- VIZO — Recurring holidays
-- A photographer picks holidays that repeat every week (days of the week,
-- 0 = Sunday … 6 = Saturday) or every month (days of the month, 1–31).
-- Holidays show as closed in their calendar and as unavailable to clients.
-- =============================================================================

alter table public.photographer_profiles
  add column holiday_mode text not null default 'weekly'
    check (holiday_mode in ('weekly', 'monthly')),
  add column holiday_days smallint[] not null default '{}';

alter table public.photographer_profiles
  add constraint photographer_profiles_holiday_days_valid check (
    (holiday_mode = 'weekly'  and holiday_days <@ '{0,1,2,3,4,5,6}'::smallint[])
    or
    (holiday_mode = 'monthly' and holiday_days <@ '{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31}'::smallint[])
  );

grant update (holiday_mode, holiday_days)
  on public.photographer_profiles to authenticated;

-- The availability function gains a "holiday" column, so it is recreated.
drop function public.photographer_availability(uuid, date, date);

create function public.photographer_availability(
  p_photographer_id uuid,
  p_from date,
  p_to date
)
returns table (
  day date,
  capacity integer,
  available integer,
  closed boolean,
  holiday boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  with p as (
    select pp.id,
           pp.team_size::integer as cap,
           pp.max_advance_days,
           pp.holiday_mode,
           pp.holiday_days,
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
  ),
  marked as (
    select days.d,
           p.*,
           cd.day is not null as is_closed,
           case p.holiday_mode
             when 'weekly'  then extract(dow from days.d)::smallint = any (p.holiday_days)
             else extract(day from days.d)::smallint = any (p.holiday_days)
           end as is_holiday
    from p
    cross join days
    left join public.photographer_closed_days cd
      on cd.photographer_id = p.id and cd.day = days.d
  )
  select m.d,
         m.cap,
         case
           when not m.is_owner
                and (m.is_closed or m.is_holiday
                     or m.d > current_date + m.max_advance_days)
             then 0
           else m.cap
         end,
         m.is_owner and m.is_closed,
         m.is_owner and m.is_holiday
  from marked m
  order by m.d;
$$;

revoke all on function public.photographer_availability(uuid, date, date) from public;
grant execute on function public.photographer_availability(uuid, date, date)
  to anon, authenticated, service_role;

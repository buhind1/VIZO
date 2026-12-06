-- =============================================================================
-- VIZO — Discovery (Phase 2, design P1)
--   * favourites: clients save photographers they like.
--   * explore_feed: a full-screen feed of work from published photographers,
--     shuffled by a seed and interleaved so every photographer gets a turn
--     before anyone appears twice.
--   * search_photographers: one search across names, categories and
--     emirates, with filters for category, emirates, date, price and
--     instant confirmation, and a choice of order.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Favourites
-- -----------------------------------------------------------------------------
create table public.favorites (
  user_id          uuid not null references public.profiles (id) on delete cascade,
  photographer_id  uuid not null references public.photographer_profiles (id) on delete cascade,
  created_at       timestamptz not null default now(),
  primary key (user_id, photographer_id)
);

create index favorites_photographer_idx on public.favorites (photographer_id);

revoke all on public.favorites from anon;
grant select, insert, delete on public.favorites to authenticated;

alter table public.favorites enable row level security;

create policy "favorites: owner reads"
  on public.favorites for select to authenticated
  using (user_id = (select auth.uid()));
create policy "favorites: owner adds"
  on public.favorites for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and (select public.can_view_photographer(photographer_id))
  );
create policy "favorites: owner removes"
  on public.favorites for delete to authenticated
  using (user_id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Explore feed
-- -----------------------------------------------------------------------------
create or replace function public.explore_feed(
  p_seed      text,
  p_category  smallint default null,
  p_limit     integer default 20,
  p_offset    integer default 0
)
returns table (
  item_id                uuid,
  storage_path           text,
  caption                text,
  photographer_id        uuid,
  display_name           text,
  specialty_category_id  smallint,
  base_emirate           text,
  rating_avg             numeric,
  rating_count           integer,
  min_price_fils         bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  with visible as (
    select pp.*
    from public.photographer_profiles pp
    where pp.is_published and pp.verification <> 'rejected'
  ),
  items as (
    select pi.id,
           pi.storage_path,
           pi.caption,
           pi.photographer_id,
           row_number() over (
             partition by pi.photographer_id
             order by md5(pi.id::text || coalesce(p_seed, ''))
           ) as turn
    from public.portfolio_items pi
    join visible v on v.id = pi.photographer_id
    where p_category is null
       or pi.category_id = p_category
       or (pi.category_id is null and exists (
             select 1 from public.photographer_categories pc
             where pc.photographer_id = pi.photographer_id
               and pc.category_id = p_category))
  )
  select i.id,
         i.storage_path,
         i.caption,
         v.id,
         v.display_name,
         v.specialty_category_id,
         v.base_emirate,
         v.rating_avg::numeric,
         v.rating_count,
         (select min(pk.price_fils) from public.packages pk
           where pk.photographer_id = v.id and pk.is_active)
  from items i
  join visible v on v.id = i.photographer_id
  order by i.turn, md5(i.photographer_id::text || coalesce(p_seed, '') || i.turn::text)
  limit least(greatest(p_limit, 1), 50)
  offset greatest(p_offset, 0);
$$;

revoke all on function public.explore_feed(text, smallint, integer, integer) from public;
grant execute on function public.explore_feed(text, smallint, integer, integer)
  to anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Search
-- p_sort: 'best' (default), 'rating', 'price' (lowest first), 'newest'.
-- available is null when no date is given; otherwise the photographers free
-- that day (closed days, holidays and dates outside the booking window give
-- 0 and are left out).
-- -----------------------------------------------------------------------------
create or replace function public.search_photographers(
  p_query      text default null,
  p_category   smallint default null,
  p_emirates   text[] default null,
  p_date       date default null,
  p_min_price  bigint default null,
  p_max_price  bigint default null,
  p_instant    boolean default false,
  p_sort       text default 'best',
  p_limit      integer default 20,
  p_offset     integer default 0,
  p_ids        uuid[] default null
)
returns table (
  photographer_id        uuid,
  display_name           text,
  specialty_category_id  smallint,
  base_emirate           text,
  rating_avg             numeric,
  rating_count           integer,
  min_price_fils         bigint,
  team_size              smallint,
  booking_mode           text,
  available              integer,
  covers                 text[]
)
language sql
stable
security definer
set search_path = ''
as $$
  with q as (
    select nullif(lower(trim(coalesce(p_query, ''))), '') as text
  ),
  base as (
    select pp.*,
           (select min(pk.price_fils) from public.packages pk
             where pk.photographer_id = pp.id and pk.is_active) as min_price
    from public.photographer_profiles pp
    where pp.is_published and pp.verification <> 'rejected'
  ),
  scored as (
    select b.*,
           case
             when p_date is null then null
             when p_date < current_date
               or p_date > current_date + b.max_advance_days
               or exists (select 1 from public.photographer_closed_days cd
                           where cd.photographer_id = b.id and cd.day = p_date)
               or (b.holiday_mode = 'weekly'
                   and extract(dow from p_date)::smallint = any (b.holiday_days))
               or (b.holiday_mode = 'monthly'
                   and extract(day from p_date)::smallint = any (b.holiday_days))
             then 0
             -- Bookings will be subtracted here in the booking phase.
             else b.team_size::integer
           end as free
    from base b, q
    where (q.text is null
           or position(q.text in lower(b.display_name)) > 0
           or exists (
             select 1 from public.photographer_categories pc
             join public.categories c on c.id = pc.category_id
             where pc.photographer_id = b.id
               and (position(q.text in lower(c.name_ar)) > 0
                    or position(q.text in lower(c.name_en)) > 0))
           or exists (
             select 1 from public.photographer_service_areas sa
             join public.emirates e on e.code = sa.emirate_code
             where sa.photographer_id = b.id
               and (position(q.text in lower(e.name_ar)) > 0
                    or position(q.text in lower(e.name_en)) > 0)))
      and (p_category is null or exists (
             select 1 from public.photographer_categories pc
             where pc.photographer_id = b.id and pc.category_id = p_category))
      and (p_emirates is null or cardinality(p_emirates) = 0 or exists (
             select 1 from public.photographer_service_areas sa
             where sa.photographer_id = b.id and sa.emirate_code = any (p_emirates)))
      and (p_min_price is null or b.min_price >= p_min_price)
      and (p_max_price is null or b.min_price <= p_max_price)
      and (not coalesce(p_instant, false) or b.booking_mode = 'instant')
      and (p_ids is null or b.id = any (p_ids))
  )
  select s.id,
         s.display_name,
         s.specialty_category_id,
         s.base_emirate,
         s.rating_avg::numeric,
         s.rating_count,
         s.min_price,
         s.team_size,
         s.booking_mode::text,
         s.free,
         array(select pi.storage_path from public.portfolio_items pi
                where pi.photographer_id = s.id
                order by pi.sort_order, pi.created_at
                limit 3)
  from scored s
  where s.free is null or s.free > 0
  order by
    case when p_sort = 'rating' then s.rating_avg end desc nulls last,
    case when p_sort = 'price' then s.min_price end asc nulls last,
    case when p_sort = 'newest' then s.created_at end desc,
    case when coalesce(p_sort, 'best') not in ('rating', 'price', 'newest')
         then s.rating_avg * ln(s.rating_count + 1) end desc nulls last,
    s.rating_count desc,
    s.created_at desc
  limit least(greatest(p_limit, 1), 50)
  offset greatest(p_offset, 0);
$$;

revoke all on function public.search_photographers(
  text, smallint, text[], date, bigint, bigint, boolean, text, integer, integer, uuid[]
) from public;
grant execute on function public.search_photographers(
  text, smallint, text[], date, bigint, bigint, boolean, text, integer, integer, uuid[]
) to anon, authenticated, service_role;

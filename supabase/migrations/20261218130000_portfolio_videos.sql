-- =============================================================================
-- VIZO — Short clips in the portfolio (photographer page, design R6 + S1)
--   * portfolio_items.media_type: 'image' (as before) or 'video'.
--   * Clips live in their own public bucket with its own size limit, under
--     <user id>/ like the photos.
--   * The explore feed and search covers stay photos only.
-- =============================================================================

alter table public.portfolio_items
  add column media_type text not null default 'image'
    check (media_type in ('image', 'video')),
  add column duration_seconds smallint
    check (duration_seconds between 1 and 60);

alter table public.portfolio_items
  add constraint portfolio_items_video_has_duration
    check ((media_type = 'video') = (duration_seconds is not null));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('portfolio-videos', 'portfolio-videos', true, 52428800,
        array['video/mp4', 'video/quicktime', 'video/webm'])
on conflict (id) do nothing;

create policy "portfolio-videos bucket: photographers upload to own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'portfolio-videos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_photographer())
  );
create policy "portfolio-videos bucket: owners delete own files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'portfolio-videos' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Same as before, with photos only.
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
    where pi.media_type = 'image'
      and (p_category is null
       or pi.category_id = p_category
       or (pi.category_id is null and exists (
             select 1 from public.photographer_categories pc
             where pc.photographer_id = pi.photographer_id
               and pc.category_id = p_category)))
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
                  and pi.media_type = 'image'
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

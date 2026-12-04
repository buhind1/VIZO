-- =============================================================================
-- VIZO — Phase 1: photographers
-- Professional profile, categories, service areas, packages, portfolio,
-- image storage, and account RPCs.
-- =============================================================================

create type public.booking_mode as enum ('instant', 'request');
create type public.verification_status as enum ('pending', 'verified', 'rejected');

-- -----------------------------------------------------------------------------
-- Helpers
-- -----------------------------------------------------------------------------
create or replace function public.is_photographer()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'photographer'
  );
$$;

revoke all on function public.is_photographer() from public;
grant execute on function public.is_photographer() to anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- Photographer profile (one per photographer account)
-- -----------------------------------------------------------------------------
create table public.photographer_profiles (
  id                     uuid primary key references public.profiles (id) on delete cascade,
  display_name           text not null check (char_length(trim(display_name)) between 2 and 80),
  bio                    text check (char_length(bio) <= 1000),
  base_emirate           text references public.emirates (code),
  years_experience       smallint check (years_experience between 0 and 60),
  instagram              text check (instagram ~ '^[A-Za-z0-9._]{1,30}$'),
  avatar_path            text,
  booking_mode           public.booking_mode not null default 'request',
  response_window_hours  smallint not null default 24 check (response_window_hours between 12 and 48),
  min_notice_hours       smallint not null default 24 check (min_notice_hours between 0 and 720),
  max_advance_days       smallint not null default 180 check (max_advance_days between 7 and 365),
  buffer_minutes         smallint not null default 30 check (buffer_minutes between 0 and 240),
  is_published           boolean not null default false,
  verification           public.verification_status not null default 'pending',
  rating_avg             numeric(2, 1) not null default 0,
  rating_count           integer not null default 0,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

comment on table public.photographer_profiles is
  'Professional profile. Public when published and not rejected. verification and rating_* are never writable by the photographer.';

create index photographer_profiles_public_idx
  on public.photographer_profiles (base_emirate)
  where is_published and verification <> 'rejected';

create trigger photographer_profiles_set_updated_at
  before update on public.photographer_profiles
  for each row execute function public.set_updated_at();

-- True when the current viewer may see this photographer's public data.
create or replace function public.can_view_photographer(p_photographer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.photographer_profiles p
    where p.id = p_photographer_id
      and ((p.is_published and p.verification <> 'rejected')
           or p.id = (select auth.uid()))
  ) or (select public.is_admin());
$$;

revoke all on function public.can_view_photographer(uuid) from public;
grant execute on function public.can_view_photographer(uuid) to anon, authenticated, service_role;

-- Rows are created only through become_photographer(); photographers edit
-- their own descriptive and booking fields.
revoke insert, update, delete on public.photographer_profiles from anon, authenticated;
grant select on public.photographer_profiles to anon, authenticated;
grant update (
  display_name, bio, base_emirate, years_experience, instagram, avatar_path,
  booking_mode, response_window_hours, min_notice_hours, max_advance_days,
  buffer_minutes, is_published
) on public.photographer_profiles to authenticated;

alter table public.photographer_profiles enable row level security;

create policy "photographer_profiles: public, own or admin"
  on public.photographer_profiles for select
  to anon, authenticated
  using ((select public.can_view_photographer(id)));

create policy "photographer_profiles: update own"
  on public.photographer_profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Categories a photographer works in
-- -----------------------------------------------------------------------------
create table public.photographer_categories (
  photographer_id  uuid not null references public.photographer_profiles (id) on delete cascade,
  category_id      smallint not null references public.categories (id),
  primary key (photographer_id, category_id)
);

create index photographer_categories_category_idx
  on public.photographer_categories (category_id);

-- -----------------------------------------------------------------------------
-- Emirates a photographer serves, with an optional travel fee
-- -----------------------------------------------------------------------------
create table public.photographer_service_areas (
  photographer_id  uuid not null references public.photographer_profiles (id) on delete cascade,
  emirate_code     text not null references public.emirates (code),
  travel_fee_fils  bigint not null default 0 check (travel_fee_fils between 0 and 10000000),
  primary key (photographer_id, emirate_code)
);

create index photographer_service_areas_emirate_idx
  on public.photographer_service_areas (emirate_code);

-- -----------------------------------------------------------------------------
-- Packages (services with a price). Money is in fils (1 AED = 100 fils).
-- -----------------------------------------------------------------------------
create table public.packages (
  id                uuid primary key default gen_random_uuid(),
  photographer_id   uuid not null references public.photographer_profiles (id) on delete cascade,
  category_id       smallint references public.categories (id),
  title             text not null check (char_length(trim(title)) between 2 and 80),
  description       text check (char_length(description) <= 1000),
  price_fils        bigint not null check (price_fils between 100 and 100000000),
  duration_minutes  integer not null check (duration_minutes between 15 and 1440),
  photos_count      smallint check (photos_count between 1 and 5000),
  delivery_days     smallint check (delivery_days between 0 and 90),
  is_active         boolean not null default true,
  sort_order        smallint not null default 0,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create index packages_photographer_idx on public.packages (photographer_id, sort_order);

create trigger packages_set_updated_at
  before update on public.packages
  for each row execute function public.set_updated_at();

-- -----------------------------------------------------------------------------
-- Portfolio (images live in the `portfolio` storage bucket under <user id>/)
-- -----------------------------------------------------------------------------
create table public.portfolio_items (
  id               uuid primary key default gen_random_uuid(),
  photographer_id  uuid not null references public.photographer_profiles (id) on delete cascade,
  category_id      smallint references public.categories (id),
  storage_path     text not null unique,
  width            integer check (width > 0),
  height           integer check (height > 0),
  caption          text check (char_length(caption) <= 300),
  sort_order       integer not null default 0,
  created_at       timestamptz not null default now()
);

create index portfolio_items_photographer_idx
  on public.portfolio_items (photographer_id, sort_order);

-- -----------------------------------------------------------------------------
-- Shared RLS for the photographer's child tables
-- -----------------------------------------------------------------------------
revoke insert, update, delete on
  public.photographer_categories,
  public.photographer_service_areas,
  public.packages,
  public.portfolio_items
from anon;

grant select on
  public.photographer_categories,
  public.photographer_service_areas,
  public.packages,
  public.portfolio_items
to anon, authenticated;

grant insert, update, delete on
  public.photographer_categories,
  public.photographer_service_areas,
  public.packages,
  public.portfolio_items
to authenticated;

alter table public.photographer_categories enable row level security;
alter table public.photographer_service_areas enable row level security;
alter table public.packages enable row level security;
alter table public.portfolio_items enable row level security;

-- photographer_categories
create policy "photographer_categories: visible with photographer"
  on public.photographer_categories for select to anon, authenticated
  using ((select public.can_view_photographer(photographer_id)));
create policy "photographer_categories: owner insert"
  on public.photographer_categories for insert to authenticated
  with check (photographer_id = (select auth.uid()));
create policy "photographer_categories: owner delete"
  on public.photographer_categories for delete to authenticated
  using (photographer_id = (select auth.uid()));

-- photographer_service_areas
create policy "service_areas: visible with photographer"
  on public.photographer_service_areas for select to anon, authenticated
  using ((select public.can_view_photographer(photographer_id)));
create policy "service_areas: owner insert"
  on public.photographer_service_areas for insert to authenticated
  with check (photographer_id = (select auth.uid()));
create policy "service_areas: owner update"
  on public.photographer_service_areas for update to authenticated
  using (photographer_id = (select auth.uid()))
  with check (photographer_id = (select auth.uid()));
create policy "service_areas: owner delete"
  on public.photographer_service_areas for delete to authenticated
  using (photographer_id = (select auth.uid()));

-- packages: the public sees active packages only
create policy "packages: active visible, own always"
  on public.packages for select to anon, authenticated
  using (
    (is_active and (select public.can_view_photographer(photographer_id)))
    or photographer_id = (select auth.uid())
    or (select public.is_admin())
  );
create policy "packages: owner insert"
  on public.packages for insert to authenticated
  with check (photographer_id = (select auth.uid()));
create policy "packages: owner update"
  on public.packages for update to authenticated
  using (photographer_id = (select auth.uid()))
  with check (photographer_id = (select auth.uid()));
create policy "packages: owner delete"
  on public.packages for delete to authenticated
  using (photographer_id = (select auth.uid()));

-- portfolio_items: images must sit in the owner's own storage folder
create policy "portfolio_items: visible with photographer"
  on public.portfolio_items for select to anon, authenticated
  using ((select public.can_view_photographer(photographer_id)));
create policy "portfolio_items: owner insert"
  on public.portfolio_items for insert to authenticated
  with check (
    photographer_id = (select auth.uid())
    and storage_path like (select auth.uid())::text || '/%'
  );
create policy "portfolio_items: owner update"
  on public.portfolio_items for update to authenticated
  using (photographer_id = (select auth.uid()))
  with check (
    photographer_id = (select auth.uid())
    and storage_path like (select auth.uid())::text || '/%'
  );
create policy "portfolio_items: owner delete"
  on public.portfolio_items for delete to authenticated
  using (photographer_id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Image storage. Public read; each user writes only inside <their id>/.
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('portfolio', 'portfolio', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']),
  ('avatars',   'avatars',   true,  5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "portfolio bucket: photographers upload to own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'portfolio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_photographer())
  );
create policy "portfolio bucket: owners update own files"
  on storage.objects for update to authenticated
  using (bucket_id = 'portfolio' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "portfolio bucket: owners delete own files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'portfolio' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars bucket: users upload to own folder"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "avatars bucket: users update own files"
  on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "avatars bucket: users delete own files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- -----------------------------------------------------------------------------
-- Account RPCs
-- -----------------------------------------------------------------------------

-- Turns the signed-in client into a photographer and creates their profile.
create or replace function public.become_photographer(p_display_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  update public.profiles set role = 'photographer'
  where id = uid and role = 'client';

  insert into public.photographer_profiles (id, display_name)
  values (uid, trim(p_display_name))
  on conflict (id) do nothing;
end;
$$;

revoke all on function public.become_photographer(text) from public, anon;
grant execute on function public.become_photographer(text) to authenticated;

-- Permanently deletes the signed-in user's account. Everything linked to it
-- (profile, photographer data, packages, portfolio rows) is removed by
-- ON DELETE CASCADE. Uploaded files are cleaned up separately.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

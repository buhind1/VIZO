-- =============================================================================
-- VIZO — Phase 0 foundation
-- Profiles & roles, emirates, categories, shared helpers and RLS.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Types
-- -----------------------------------------------------------------------------
create type public.user_role as enum ('client', 'photographer', 'admin');

-- -----------------------------------------------------------------------------
-- Helpers
-- -----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- Profiles (one row per auth user)
-- -----------------------------------------------------------------------------
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  role         public.user_role not null default 'client',
  full_name    text check (char_length(full_name) <= 120),
  phone        text check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  avatar_path  text,
  locale       text not null default 'ar' check (locale in ('ar', 'en')),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

comment on table public.profiles is 'Public profile for every auth user. role is never writable by the user.';

create index profiles_role_idx on public.profiles (role);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Admin check used by RLS policies. SECURITY DEFINER so it can read profiles
-- without recursing into the profiles policies.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role = 'admin'
  );
$$;

revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated, service_role;

-- Create a profile automatically on sign-up. A user may ask to be a
-- photographer through sign-up metadata; admin can never be self-assigned.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_role text := new.raw_user_meta_data ->> 'role';
  requested_locale text := new.raw_user_meta_data ->> 'locale';
begin
  insert into public.profiles (id, role, full_name, locale)
  values (
    new.id,
    case when requested_role = 'photographer'
         then 'photographer'::public.user_role
         else 'client'::public.user_role end,
    nullif(left(trim(new.raw_user_meta_data ->> 'full_name'), 120), ''),
    case when requested_locale in ('ar', 'en') then requested_locale else 'ar' end
  );
  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Privileges: users may only edit their own descriptive fields, never role/id.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, phone, avatar_path, locale) on public.profiles to authenticated;

alter table public.profiles enable row level security;

create policy "profiles: read own or admin"
  on public.profiles for select
  to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()));

create policy "profiles: update own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Emirates (reference data)
-- -----------------------------------------------------------------------------
create table public.emirates (
  code        text primary key check (code ~ '^[A-Z]{3}$'),
  name_ar     text not null,
  name_en     text not null,
  sort_order  smallint not null default 0
);

insert into public.emirates (code, name_ar, name_en, sort_order) values
  ('AUH', 'أبوظبي',       'Abu Dhabi',      1),
  ('DXB', 'دبي',          'Dubai',          2),
  ('SHJ', 'الشارقة',      'Sharjah',        3),
  ('AJM', 'عجمان',        'Ajman',          4),
  ('UAQ', 'أم القيوين',   'Umm Al Quwain',  5),
  ('RAK', 'رأس الخيمة',   'Ras Al Khaimah', 6),
  ('FUJ', 'الفجيرة',      'Fujairah',       7);

revoke insert, update, delete on public.emirates from anon, authenticated;
grant select on public.emirates to anon, authenticated;

alter table public.emirates enable row level security;

create policy "emirates: readable by everyone"
  on public.emirates for select
  to anon, authenticated
  using (true);

-- -----------------------------------------------------------------------------
-- Photography categories
-- -----------------------------------------------------------------------------
create table public.categories (
  id          smallint generated always as identity primary key,
  slug        text not null unique check (slug ~ '^[a-z][a-z0-9_]*$'),
  name_ar     text not null,
  name_en     text not null,
  icon        text,
  sort_order  smallint not null default 0,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create trigger categories_set_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

insert into public.categories (slug, name_ar, name_en, icon, sort_order) values
  ('weddings',  'أعراس',              'Weddings',  'favorite',        1),
  ('kids',      'أطفال',              'Kids',      'child_care',      2),
  ('products',  'منتجات',             'Products',  'inventory_2',     3),
  ('food',      'مطاعم',              'Food & Restaurants', 'restaurant', 4),
  ('fashion',   'أزياء',              'Fashion',   'checkroom',       5),
  ('portraits', 'جلسات تصوير شخصية', 'Portraits', 'portrait',        6),
  ('events',    'مناسبات',            'Events',    'celebration',     7);

revoke insert, update, delete on public.categories from anon;
grant select on public.categories to anon, authenticated;
grant insert, update, delete on public.categories to authenticated;

alter table public.categories enable row level security;

create policy "categories: active readable by everyone"
  on public.categories for select
  to anon, authenticated
  using (is_active or (select public.is_admin()));

create policy "categories: admin insert"
  on public.categories for insert
  to authenticated
  with check ((select public.is_admin()));

create policy "categories: admin update"
  on public.categories for update
  to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

create policy "categories: admin delete"
  on public.categories for delete
  to authenticated
  using ((select public.is_admin()));

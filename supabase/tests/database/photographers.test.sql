-- Run with: supabase test db
begin;
select plan(23);

-- Users ---------------------------------------------------------------------------
insert into auth.users (id, email, raw_user_meta_data) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'photo@test.vizo', '{"full_name": "مصور"}'),
  ('aaaaaaaa-0000-0000-0000-000000000002', 'other@test.vizo', '{}'),
  ('aaaaaaaa-0000-0000-0000-000000000003', 'client@test.vizo', '{}');

-- Becoming a photographer ---------------------------------------------------------
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "aaaaaaaa-0000-0000-0000-000000000001", "role": "authenticated"}';

select lives_ok($$ select public.become_photographer('استوديو تجريبي') $$,
  'a client can become a photographer');
select is((select role::text from public.profiles where id = 'aaaaaaaa-0000-0000-0000-000000000001'),
  'photographer', 'their role changes to photographer');
select is((select display_name from public.photographer_profiles where id = 'aaaaaaaa-0000-0000-0000-000000000001'),
  'استوديو تجريبي', 'their photographer profile is created');
select lives_ok($$ select public.become_photographer('again') $$,
  'calling it twice is harmless');

select lives_ok($$
  update public.photographer_profiles
  set bio = 'نبذة', base_emirate = 'DXB', booking_mode = 'instant', buffer_minutes = 45
  where id = 'aaaaaaaa-0000-0000-0000-000000000001'
$$, 'a photographer edits their own profile and booking settings');

select throws_ok($$
  update public.photographer_profiles set verification = 'verified'
  where id = 'aaaaaaaa-0000-0000-0000-000000000001'
$$, '42501', null, 'a photographer cannot verify themselves');

select throws_ok($$
  update public.photographer_profiles set rating_avg = 5
  where id = 'aaaaaaaa-0000-0000-0000-000000000001'
$$, '42501', null, 'a photographer cannot set their own rating');

select lives_ok($$
  insert into public.photographer_categories (photographer_id, category_id)
  select 'aaaaaaaa-0000-0000-0000-000000000001', id from public.categories where slug in ('weddings', 'events')
$$, 'a photographer picks their categories');

select lives_ok($$
  insert into public.photographer_service_areas (photographer_id, emirate_code, travel_fee_fils)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'DXB', 0),
         ('aaaaaaaa-0000-0000-0000-000000000001', 'SHJ', 10000)
$$, 'a photographer sets the emirates they serve');

select lives_ok($$
  insert into public.packages (photographer_id, title, price_fils, duration_minutes, is_active)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'باقة العرس', 450000, 240, true),
         ('aaaaaaaa-0000-0000-0000-000000000001', 'مسودة', 10000, 60, false)
$$, 'a photographer adds packages');

select throws_ok($$
  insert into public.portfolio_items (photographer_id, storage_path)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000002/x.jpg')
$$, '42501', null, 'portfolio rows must point to the owner''s own folder');

select lives_ok($$
  insert into public.portfolio_items (photographer_id, storage_path)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001/one.jpg')
$$, 'a photographer adds a portfolio item in their folder');

select lives_ok($$
  insert into storage.objects (bucket_id, name, owner)
  values ('portfolio', 'aaaaaaaa-0000-0000-0000-000000000001/one.jpg', 'aaaaaaaa-0000-0000-0000-000000000001')
$$, 'a photographer uploads to their own portfolio folder');

select throws_ok($$
  insert into storage.objects (bucket_id, name, owner)
  values ('portfolio', 'aaaaaaaa-0000-0000-0000-000000000002/evil.jpg', 'aaaaaaaa-0000-0000-0000-000000000001')
$$, '42501', null, 'nobody uploads into another user''s folder');

-- Another signed-in user ------------------------------------------------------------
set local "request.jwt.claims" to '{"sub": "aaaaaaaa-0000-0000-0000-000000000002", "role": "authenticated"}';

select throws_ok($$
  insert into public.packages (photographer_id, title, price_fils, duration_minutes)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'hijack', 100, 60)
$$, '42501', null, 'nobody adds packages to someone else''s profile');

select throws_ok($$
  insert into storage.objects (bucket_id, name, owner)
  values ('portfolio', 'aaaaaaaa-0000-0000-0000-000000000002/a.jpg', 'aaaaaaaa-0000-0000-0000-000000000002')
$$, '42501', null, 'clients cannot upload to the portfolio bucket');

-- Visibility ------------------------------------------------------------------------
set local role anon;
set local "request.jwt.claims" to '';
select is((select count(*)::int from public.photographer_profiles), 0,
  'unpublished photographers are hidden from visitors');

reset role;
update public.photographer_profiles set is_published = true
  where id = 'aaaaaaaa-0000-0000-0000-000000000001';

set local role anon;
select is((select count(*)::int from public.photographer_profiles), 1,
  'published photographers are visible to visitors');
select is((select count(*)::int from public.packages), 1,
  'visitors see active packages only');
select is((select count(*)::int from public.photographer_service_areas), 2,
  'visitors see the emirates a photographer serves');

reset role;
update public.photographer_profiles set verification = 'rejected'
  where id = 'aaaaaaaa-0000-0000-0000-000000000001';
set local role anon;
select is((select count(*)::int from public.photographer_profiles), 0,
  'rejected photographers are hidden');

-- Account deletion ------------------------------------------------------------------
reset role;
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "aaaaaaaa-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$ select public.delete_my_account() $$, 'a user can delete their own account');
reset role;
select is(
  (select count(*)::int from public.packages
   where photographer_id = 'aaaaaaaa-0000-0000-0000-000000000001'),
  0, 'deleting the account removes the photographer''s data');

select * from finish();
rollback;

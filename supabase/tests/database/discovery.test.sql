-- Run with: supabase test db
begin;
select plan(18);

insert into auth.users (id, email, raw_user_meta_data) values
  ('cccccccc-0000-0000-0000-000000000001', 'luma@test.vizo', '{}'),
  ('cccccccc-0000-0000-0000-000000000002', 'hidden@test.vizo', '{}'),
  ('cccccccc-0000-0000-0000-000000000003', 'client@test.vizo', '{}');

set local role authenticated;
set local "request.jwt.claims" to '{"sub": "cccccccc-0000-0000-0000-000000000001", "role": "authenticated"}';
select public.become_photographer('استوديو لمسة');
set local "request.jwt.claims" to '{"sub": "cccccccc-0000-0000-0000-000000000002", "role": "authenticated"}';
select public.become_photographer('مصوّر مخفي');
reset role;

-- Luma is published, works in weddings in Dubai, has two photos and a package.
update public.photographer_profiles
  set is_published = true, team_size = 3, booking_mode = 'instant'
  where id = 'cccccccc-0000-0000-0000-000000000001';
insert into public.photographer_categories (photographer_id, category_id)
  select 'cccccccc-0000-0000-0000-000000000001', id from public.categories where slug = 'weddings';
insert into public.photographer_service_areas (photographer_id, emirate_code)
  values ('cccccccc-0000-0000-0000-000000000001', 'DXB');
insert into public.packages (photographer_id, title, price_fils, duration_minutes)
  values ('cccccccc-0000-0000-0000-000000000001', 'باقة الزفاف', 350000, 480);
insert into public.portfolio_items (photographer_id, storage_path) values
  ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001/a.jpg'),
  ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001/b.jpg');
-- The hidden photographer has work but is not published.
insert into public.portfolio_items (photographer_id, storage_path) values
  ('cccccccc-0000-0000-0000-000000000002', 'cccccccc-0000-0000-0000-000000000002/x.jpg');
-- Luma also has a clip, listed first.
insert into public.portfolio_items (photographer_id, storage_path, media_type, duration_seconds, sort_order) values
  ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001/c.mp4', 'video', 24, -1);

select throws_ok($$
  insert into public.portfolio_items (photographer_id, storage_path, media_type, duration_seconds)
  values ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001/d.mp4', 'video', 61)
$$, '23514', null, 'clips are at most a minute long');
select throws_ok($$
  insert into public.portfolio_items (photographer_id, storage_path, media_type)
  values ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001/d.mp4', 'video')
$$, '23514', null, 'a clip needs its duration');

insert into public.photographer_closed_days (photographer_id, day)
  values ('cccccccc-0000-0000-0000-000000000001', current_date + 3);

-- Feed -----------------------------------------------------------------------------------
set local role anon;
set local "request.jwt.claims" to '{"role": "anon"}';

select is((select count(*)::int from public.explore_feed('seed')), 2,
  'the feed shows published work only');
select is((select min_price_fils from public.explore_feed('seed') limit 1), 350000::bigint,
  'feed items carry the lowest package price');
select is((select count(*)::int from public.explore_feed('seed', (select id from public.categories where slug = 'products'))), 0,
  'the feed can be narrowed to a category');
select results_eq(
  $$ select item_id from public.explore_feed('seed') $$,
  $$ select item_id from public.explore_feed('seed') $$,
  'the same seed gives the same order');

select is((select count(*)::int from public.explore_feed('seed') where storage_path like '%.mp4'), 0,
  'the feed shows photos only');

-- Search ---------------------------------------------------------------------------------
select is((select count(*)::int from public.search_photographers()), 1,
  'search lists published photographers only');
select is((select cardinality(covers) from public.search_photographers()), 2,
  'search covers are photos only');
select is((select count(*)::int from public.search_photographers('لمسة')), 1,
  'search matches the name');
select is((select count(*)::int from public.search_photographers('أعراس')), 1,
  'search matches a category name');
select is((select count(*)::int from public.search_photographers('dubai')), 1,
  'search matches an emirate the photographer covers');
select is((select count(*)::int from public.search_photographers(p_emirates => array['AUH'])), 0,
  'the emirate filter leaves out other emirates');
select is((select count(*)::int from public.search_photographers(p_max_price => 100000)), 0,
  'the price filter uses the lowest package price');
select is((select available from public.search_photographers(p_date => current_date + 1)), 3,
  'a date shows how many photographers are free');
select is((select count(*)::int from public.search_photographers(p_date => current_date + 3)), 0,
  'a closed day leaves the photographer out');

-- Favourites -----------------------------------------------------------------------------
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "cccccccc-0000-0000-0000-000000000003", "role": "authenticated"}';

select lives_ok($$
  insert into public.favorites (user_id, photographer_id)
  values ('cccccccc-0000-0000-0000-000000000003', 'cccccccc-0000-0000-0000-000000000001')
$$, 'a client saves a photographer');

set local "request.jwt.claims" to '{"sub": "cccccccc-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((select count(*)::int from public.favorites), 0,
  'nobody else sees a client''s favourites');

select * from finish();
rollback;

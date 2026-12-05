-- Run with: supabase test db
begin;
select plan(17);

insert into auth.users (id, email, raw_user_meta_data) values
  ('bbbbbbbb-0000-0000-0000-000000000001', 'team@test.vizo', '{}'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'client@test.vizo', '{}');

-- The photographer sets up a team of three --------------------------------------------
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "bbbbbbbb-0000-0000-0000-000000000001", "role": "authenticated"}';
select public.become_photographer('استوديو الفريق');

select lives_ok($$
  update public.photographer_profiles
  set team_size = 3,
      specialty_category_id = (select id from public.categories where slug = 'weddings')
  where id = 'bbbbbbbb-0000-0000-0000-000000000001'
$$, 'a photographer sets their team size and specialty');

select throws_ok($$
  update public.photographer_profiles set team_size = 0
  where id = 'bbbbbbbb-0000-0000-0000-000000000001'
$$, '23514', null, 'a team has at least one photographer');

select lives_ok($$
  insert into public.photographer_closed_days (photographer_id, day)
  values ('bbbbbbbb-0000-0000-0000-000000000001', current_date + 2)
$$, 'a photographer closes a day');

select is(
  (select count(*)::int from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date, current_date + 6)),
  7, 'one row per day in the range');

select is(
  (select capacity from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date, current_date)),
  3, 'capacity equals the team size');

select ok(
  (select closed from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 2, current_date + 2)),
  'the owner sees their closed day as closed');

select is(
  (select count(*)::int from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date, current_date + 400)),
  63, 'at most 63 days are returned');

select lives_ok($$
  update public.photographer_profiles
  set holiday_mode = 'weekly',
      holiday_days = array[extract(dow from current_date + 4)::smallint]
  where id = 'bbbbbbbb-0000-0000-0000-000000000001'
$$, 'a photographer picks a weekly holiday');

select ok(
  (select holiday from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 4, current_date + 4)),
  'the owner sees the weekly holiday');

select ok(
  (select holiday from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 11, current_date + 11)),
  'the holiday repeats the next week');

select throws_ok($$
  update public.photographer_profiles
  set holiday_mode = 'weekly', holiday_days = '{7}'
  where id = 'bbbbbbbb-0000-0000-0000-000000000001'
$$, '23514', null, 'a weekly holiday is a day of the week');

-- A client --------------------------------------------------------------------------------
reset role;
update public.photographer_profiles set is_published = true
  where id = 'bbbbbbbb-0000-0000-0000-000000000001';

set local role authenticated;
set local "request.jwt.claims" to '{"sub": "bbbbbbbb-0000-0000-0000-000000000002", "role": "authenticated"}';

select is((select count(*)::int from public.photographer_closed_days), 0,
  'others cannot read a photographer''s closed days');

select throws_ok($$
  insert into public.photographer_closed_days (photographer_id, day)
  values ('bbbbbbbb-0000-0000-0000-000000000001', current_date + 3)
$$, '42501', null, 'nobody closes days for someone else');

select is(
  (select available from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 2, current_date + 2)),
  0, 'a closed day shows as unavailable to clients');

select ok(
  not (select closed from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 2, current_date + 2)),
  'clients are not told that the day was closed');

select is(
  (select available from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 1, current_date + 1)),
  3, 'an open day shows the whole team as available');

select is(
  (select available from public.photographer_availability(
     'bbbbbbbb-0000-0000-0000-000000000001', current_date + 4, current_date + 4)),
  0, 'a holiday shows as unavailable to clients');

select * from finish();
rollback;

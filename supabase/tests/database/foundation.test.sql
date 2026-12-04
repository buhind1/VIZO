-- Run with: supabase test db
begin;
select plan(13);

-- Reference data ----------------------------------------------------------------
select is((select count(*)::int from public.emirates), 7, 'all seven emirates are seeded');
select is((select count(*)::int from public.categories), 7, 'all seven categories are seeded');

-- Sign-up trigger ---------------------------------------------------------------
insert into auth.users (id, email, raw_user_meta_data) values
  ('11111111-1111-1111-1111-111111111111', 'client@test.vizo',
   '{"full_name": "عميل تجريبي"}'),
  ('22222222-2222-2222-2222-222222222222', 'photo@test.vizo',
   '{"full_name": "Photographer", "role": "photographer", "locale": "en"}'),
  ('33333333-3333-3333-3333-333333333333', 'sneaky@test.vizo',
   '{"role": "admin"}');

select is(
  (select role::text from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
  'client', 'default role is client');
select is(
  (select role::text from public.profiles where id = '22222222-2222-2222-2222-222222222222'),
  'photographer', 'photographer role can be requested at sign-up');
select is(
  (select locale from public.profiles where id = '22222222-2222-2222-2222-222222222222'),
  'en', 'locale is taken from sign-up metadata');
select is(
  (select role::text from public.profiles where id = '33333333-3333-3333-3333-333333333333'),
  'client', 'admin role cannot be self-assigned');

-- RLS as an ordinary user -------------------------------------------------------
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';

select is((select count(*)::int from public.profiles), 1, 'a user sees only their own profile');

update public.profiles set full_name = 'اسم جديد'
  where id = '11111111-1111-1111-1111-111111111111';
select is(
  (select full_name from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
  'اسم جديد', 'a user can edit their own name');

select throws_ok(
  $$ update public.profiles set role = 'admin' where id = '11111111-1111-1111-1111-111111111111' $$,
  '42501', null, 'a user cannot change their own role');

update public.profiles set full_name = 'hacked'
  where id = '22222222-2222-2222-2222-222222222222';
reset role;
select is(
  (select full_name from public.profiles where id = '22222222-2222-2222-2222-222222222222'),
  'Photographer', 'a user cannot edit someone else''s profile');

set local role authenticated;
select throws_ok(
  $$ insert into public.categories (slug, name_ar, name_en) values ('x', 'x', 'x') $$,
  '42501', null, 'a non-admin cannot add categories');

-- Admins ------------------------------------------------------------------------
reset role;
update public.profiles set role = 'admin' where id = '33333333-3333-3333-3333-333333333333';
set local role authenticated;
set local "request.jwt.claims" to '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}';
select is((select count(*)::int from public.profiles), 3, 'an admin can see every profile');

-- Anonymous visitors ------------------------------------------------------------
set local role anon;
set local "request.jwt.claims" to '';
select is((select count(*)::int from public.categories), 7, 'visitors can browse categories');

select * from finish();
rollback;

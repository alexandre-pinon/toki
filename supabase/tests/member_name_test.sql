-- Apple gives the name on the first sign-in only: the app saves it as the Member name, even before the Solo household exists.
begin;

select plan(5);

-- A brand new Apple user: no name in the metadata, no Household yet
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-00000000a991', 'authenticated', 'authenticated', 'apple@privaterelay.appleid.com', '{}', now(), now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "e0000000-0000-0000-0000-00000000a991", "role": "authenticated"}', true);

select lives_ok($$select public.set_my_member_name('  Jeanne Dupont  ')$$, 'A new user names their Member before having a Household');
select results_eq(
  $$select name from public.household_members$$,
  array['Jeanne Dupont'],
  'The trimmed name is saved on the Member of their new Solo household'
);
select results_eq($$select public.create_solo_household()$$, $$select public.my_household_id()$$, 'Naming did not create a second Household');
select results_eq($$select name from public.household_members$$, array['Jeanne Dupont'], 'A later sign-in keeps the name');

-- Alice renames herself only
select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);
select public.set_my_member_name('Alice M.');
select results_eq(
  $$select name from public.household_members where user_id in ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222') order by name$$,
  array['Alice M.', 'Bob Durand'],
  'Naming changes only the caller''s Member'
);

select * from finish();

rollback;

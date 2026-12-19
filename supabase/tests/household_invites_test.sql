-- Invite codes: a Member invites, a person joins once with the code, within 7 days.
begin;

select plan(15);

set local role authenticated;

-- Alice invites. Oscar, alone in his Household with a Recipe, joins her.
select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);
select set_config('test.code_for_oscar', public.create_invite_code(), true);

select matches(
  current_setting('test.code_for_oscar'),
  '^[A-HJ-NP-Z2-9]{6}$',
  'An Invite code is 6 characters without ambiguous ones'
);

select set_config('request.jwt.claims', '{"sub": "44444444-4444-4444-4444-444444444444", "role": "authenticated"}', true);
select is(
  public.join_household(lower(current_setting('test.code_for_oscar'))),
  'd0000000-0000-0000-0000-000000000001'::uuid,
  'Oscar joins Alice''s Household, whatever the case he types'
);
select results_eq($$select count(*) from public.recipes$$, array[3::bigint], 'Oscar sees the Recipes of his new Household');
select is_empty(
  $$select 1 from public.recipes where id = 'b0000000-0000-0000-0000-000000000101'$$,
  'Oscar no longer sees his old Recipe'
);

reset role;
select is_empty(
  $$select 1 from public.households where id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.recipes where household_id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.ingredients where household_id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.meals where household_id = 'd0000000-0000-0000-0000-000000000004'$$,
  'Joining deletes the old Solo household and its data'
);
set local role authenticated;

-- A code works once
select set_config('request.jwt.claims', '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}', true);
select throws_ok(
  format('select public.join_household(%L)', current_setting('test.code_for_oscar')),
  'TK002', null, 'A used code fails as used'
);
select throws_ok($$select public.join_household('ZZZZZZ')$$, 'TK001', null, 'An unknown code fails');

-- A code lasts 7 days
select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);
select set_config('test.code_8_days_old', public.create_invite_code(), true);
select set_config('test.code_6_days_old', public.create_invite_code(), true);
reset role;
update public.household_invites
set created_at = created_at - interval '7 days 1 minute', expires_at = expires_at - interval '7 days 1 minute'
where code = current_setting('test.code_8_days_old');
update public.household_invites
set created_at = created_at - interval '6 days 23 hours', expires_at = expires_at - interval '6 days 23 hours'
where code = current_setting('test.code_6_days_old');
set local role authenticated;

select set_config('request.jwt.claims', '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}', true);
select throws_ok(
  format('select public.join_household(%L)', current_setting('test.code_8_days_old')),
  'TK003', null, 'A code older than 7 days fails as expired'
);

-- Joining your own Household
select set_config('request.jwt.claims', '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}', true);
select throws_ok(
  format('select public.join_household(%L)', current_setting('test.code_6_days_old')),
  'TK004', null, 'A Member can''t join their own Household'
);

-- Bob leaves Alice for Chloé: Alice's Household keeps everything
select set_config('request.jwt.claims', '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}', true);
select set_config('test.code_for_bob', public.create_invite_code(), true);
select set_config('request.jwt.claims', '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}', true);
select is(
  public.join_household(current_setting('test.code_for_bob')),
  'd0000000-0000-0000-0000-000000000003'::uuid,
  'Bob joins Chloé''s Household'
);
select results_eq(
  $$select name from public.household_members order by name$$,
  array['Bob Durand', 'Chloé Petit'],
  'Bob and Chloé are the Members of his new Household'
);

select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);
select results_eq(
  $$select count(*) from public.recipes$$,
  array[3::bigint],
  'Joining from a Household with other Members deletes nothing'
);

-- A code made in the last 6 days 23 hours still works
select set_config('request.jwt.claims', '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}', true);
select is(
  public.join_household(current_setting('test.code_6_days_old')),
  'd0000000-0000-0000-0000-000000000001'::uuid,
  'A code younger than 7 days works'
);

-- Codes are made only through create_invite_code, for the caller's own Household
select set_config('request.jwt.claims', '{"sub": "44444444-4444-4444-4444-444444444444", "role": "authenticated"}', true);
select throws_ok(
  $$insert into public.household_invites (code, household_id) values ('ABCDEF', 'd0000000-0000-0000-0000-000000000003')$$,
  '42501', null, 'A user can''t create a code for another Household'
);
select is_empty(
  $$select 1 from public.household_invites$$,
  'A user reads no Invite code'
);

select * from finish();

rollback;

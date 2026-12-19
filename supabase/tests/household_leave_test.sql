-- Leaving a Household: the leaver gets a new Solo household, the others keep the shared data.
begin;

select plan(7);

set local role authenticated;

-- Chloé is alone in her Household: nothing to leave
select set_config('request.jwt.claims', '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}', true);
select throws_ok($$select public.leave_household()$$, 'TK005', null, 'The only Member can''t leave');
select results_eq(
  $$select household_id from public.household_members$$,
  array['d0000000-0000-0000-0000-000000000003'::uuid],
  'The only Member stays in their Household'
);

-- Bob leaves Alice
select set_config('request.jwt.claims', '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}', true);
select set_config('test.bob_new_household_id', public.leave_household()::text, true);

select isnt(
  current_setting('test.bob_new_household_id')::uuid,
  'd0000000-0000-0000-0000-000000000001'::uuid,
  'Bob gets a new Household'
);
select results_eq(
  $$select name from public.household_members$$,
  array['Bob Durand'],
  'Bob is the only Member of his new Household'
);
select is_empty(
  $$select 1 from public.recipes union all select 1 from public.meals union all select 1 from public.shopping_items$$,
  'Bob takes no shared data with him'
);

select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);
select results_eq($$select count(*) from public.recipes$$, array[3::bigint], 'Alice keeps the shared Recipes');
select results_eq($$select name from public.household_members$$, array['Alice Martin'], 'Alice no longer sees Bob as a Member');

select * from finish();

rollback;

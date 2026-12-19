begin;

select plan(3);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);

select is(
  (select count(*) from public.recipes),
  3::bigint,
  'Alice sees her own Recipes'
);

select set_config('request.jwt.claims', '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}', true);

select is_empty(
  'select id from public.recipes',
  'Bob sees no Recipe of Alice'
);

select is_empty(
  'select id from public.shopping_items',
  'Bob sees no Shopping item of Alice'
);

select * from finish();

rollback;

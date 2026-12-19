-- Per-user rows from before Households end up as one Household per user that owns all of them.
begin;

select plan(9);

-- Rebuild the pre-Household shape: rows carry only user_id, the Ingredient catalog has no owner.
alter table public.recipes alter column household_id drop not null, alter column household_id drop default;
alter table public.meals alter column household_id drop not null, alter column household_id drop default;
alter table public.shopping_items alter column household_id drop not null, alter column household_id drop default;
alter table public.ingredients alter column household_id drop not null, alter column household_id drop default;

insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-000000000001', 'authenticated', 'authenticated', 'legacy1@example.com', '{"full_name": "Legacy One"}', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-000000000002', 'authenticated', 'authenticated', 'legacy2@example.com', '{"full_name": "Legacy Two"}', now(), now());

insert into public.ingredients (id, name, category, updated_at)
values ('f0000000-0000-0000-0000-000000000001', 'Farine ancienne', 'cereals', now());

insert into public.recipes (id, user_id, name, type, servings, instructions, updated_at)
values
  ('f1000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001', 'Crêpes', 'dessert', 4, '[]', now()),
  ('f1000000-0000-0000-0000-000000000002', 'e0000000-0000-0000-0000-000000000002', 'Pain', 'side', 4, '[]', now());

insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at)
values
  ('f1000000-0000-0000-0000-000000000001', 'f0000000-0000-0000-0000-000000000001', 250, 'g', now()),
  ('f1000000-0000-0000-0000-000000000002', 'f0000000-0000-0000-0000-000000000001', 500, 'g', now());

insert into public.meals (id, user_id, recipe_id, date, servings, updated_at)
values ('f2000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', current_date + 1, 4, now());

insert into public.shopping_items (user_id, name, category, updated_at)
values ('e0000000-0000-0000-0000-000000000001', 'lait', 'dairy_products', now());

select public.backfill_households();

select results_eq(
  $$select count(distinct household_id), count(*) from public.household_members where user_id in ('e0000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000002')$$,
  $$values (2::bigint, 2::bigint)$$,
  'Each legacy user is the only Member of their own Solo household'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "e0000000-0000-0000-0000-000000000001", "role": "authenticated"}', true);

select isnt(public.my_household_id(), null, 'A legacy user is a Member of a Household');
select results_eq($$select name from public.recipes$$, array['Crêpes'], 'The Household owns its user''s Recipes only');
select results_eq($$select id from public.meals$$, array['f2000000-0000-0000-0000-000000000001'::uuid], 'The Household owns its user''s Meals');
select results_eq(
  $$select name from public.shopping_items order by name$$,
  array['Farine ancienne', 'lait'],
  'The Household owns its user''s Shopping items, by hand and from Meals'
);
select results_eq(
  $$select i.name from public.recipes_to_ingredients ri join public.ingredients i on i.id = ri.ingredient_id$$,
  array['Farine ancienne'],
  'The Household''s Recipe ingredients point to its own Ingredients'
);
select results_eq(
  $$select count(*) from public.household_members$$,
  array[1::bigint],
  'Each legacy user gets a Solo household'
);

select set_config('request.jwt.claims', '{"sub": "e0000000-0000-0000-0000-000000000002", "role": "authenticated"}', true);

select results_eq($$select name from public.recipes$$, array['Pain'], 'The other legacy user owns their own Recipes');
select results_eq(
  $$select i.name from public.recipes_to_ingredients ri join public.ingredients i on i.id = ri.ingredient_id$$,
  array['Farine ancienne'],
  'Each Household gets its own copy of the shared Ingredients'
);

select * from finish();

rollback;

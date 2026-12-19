-- Oscar is an outsider: he can't read or change the Household of Alice and Bob, even with known ids.
begin;

select plan(30);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "44444444-4444-4444-4444-444444444444", "role": "authenticated"}', true);

-- Select
select is_empty($$select 1 from public.recipes where id = 'b0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Recipe of another Household');
select is_empty($$select 1 from public.meals where id = 'c0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Meal of another Household');
select is_empty($$select 1 from public.ingredients where id = 'a0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Ingredient of another Household');
select is_empty($$select 1 from public.recipes_to_ingredients where recipe_id = 'b0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Recipe ingredient of another Household');
select is_empty($$select 1 from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Shopping item of another Household');
select is_empty($$select 1 from public.upcoming_meals_shopping_items where household_id = 'd0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Shopping list line of another Household');
select is_empty($$select 1 from public.household_members where household_id = 'd0000000-0000-0000-0000-000000000001'$$, 'Outsider reads no Member of another Household');

-- Insert into another Household
select throws_ok(
  $$insert into public.recipes (name, type, servings, updated_at, household_id) values ('Intrus', 'main', 2, now(), 'd0000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'Outsider inserts no Recipe into another Household'
);
select throws_ok(
  $$insert into public.ingredients (name, category, updated_at, household_id) values ('Intrus', 'other', now(), 'd0000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'Outsider inserts no Ingredient into another Household'
);
select throws_ok(
  $$insert into public.shopping_items (name, category, updated_at, household_id) values ('intrus', 'other', now(), 'd0000000-0000-0000-0000-000000000001')$$,
  '42501', null, 'Outsider inserts no Shopping item into another Household'
);
select throws_ok(
  $$insert into public.meals (recipe_id, date, servings, updated_at) values ('b0000000-0000-0000-0000-000000000001', current_date, 2, now())$$,
  '42501', null, 'Outsider plans no Meal of another Household''s Recipe'
);
select throws_ok(
  $$insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at) values ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000101', 1, 'g', now())$$,
  '42501', null, 'Outsider adds no Recipe ingredient to another Household''s Recipe'
);
select throws_ok(
  $$insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at) values ('b0000000-0000-0000-0000-000000000101', 'a0000000-0000-0000-0000-000000000001', 1, 'g', now())$$,
  '42501', null, 'Outsider uses no Ingredient of another Household'
);

-- Update and delete match nothing
select is_empty($$update public.recipes set name = 'Volé' where id = 'b0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider updates no Recipe of another Household');
select is_empty($$update public.meals set servings = 9 where id = 'c0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider updates no Meal of another Household');
select is_empty($$update public.ingredients set name = 'Volé' where id = 'a0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider updates no Ingredient of another Household');
select is_empty($$update public.shopping_items set checked = true where household_id = 'd0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider updates no Shopping item of another Household');
select is_empty($$update public.recipes_to_ingredients set quantity = 9 where recipe_id = 'b0000000-0000-0000-0000-000000000001' returning recipe_id$$, 'Outsider updates no Recipe ingredient of another Household');
select is_empty($$update public.households set id = id where id = 'd0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider updates no Household');
select is_empty($$update public.household_members set name = 'Volé' where household_id = 'd0000000-0000-0000-0000-000000000001' returning user_id$$, 'Outsider updates no Member of another Household');
select throws_ok(
  $$insert into public.households default values$$,
  '42501', null, 'Outsider inserts no Household'
);
select throws_ok(
  $$insert into public.household_members (user_id, household_id, name) values ('44444444-4444-4444-4444-444444444444', 'd0000000-0000-0000-0000-000000000001', 'Oscar')$$,
  '42501', null, 'Outsider joins no Household'
);
select throws_ok(
  $$update public.recipes set household_id = 'd0000000-0000-0000-0000-000000000001' where id = 'b0000000-0000-0000-0000-000000000101'$$,
  '42501', null, 'Outsider moves no Recipe into another Household'
);
select is_empty($$delete from public.recipes where id = 'b0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider deletes no Recipe of another Household');
select is_empty($$delete from public.meals where id = 'c0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider deletes no Meal of another Household');
select is_empty($$delete from public.ingredients where id = 'a0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider deletes no Ingredient of another Household');
select is_empty($$delete from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider deletes no Shopping item of another Household');
select is_empty($$delete from public.recipes_to_ingredients where recipe_id = 'b0000000-0000-0000-0000-000000000001' returning recipe_id$$, 'Outsider deletes no Recipe ingredient of another Household');
select is_empty($$delete from public.households where id = 'd0000000-0000-0000-0000-000000000001' returning id$$, 'Outsider deletes no Household');
select is_empty($$delete from public.household_members where household_id = 'd0000000-0000-0000-0000-000000000001' returning user_id$$, 'Outsider deletes no Member of another Household');

select * from finish();

rollback;

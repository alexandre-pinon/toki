-- Deleting a user: the last Member takes the Household and its data along, a shared Household keeps its data.
begin;

select plan(9);

-- Oscar is the only Member of his Household
select isnt_empty($$select 1 from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000004'$$, 'Oscar''s Household starts with Shopping items');

delete from auth.users where id = '44444444-4444-4444-4444-444444444444';

select is_empty($$select 1 from public.households where id = 'd0000000-0000-0000-0000-000000000004'$$, 'Deleting the last Member deletes the Household');
select is_empty(
  $$
    select 1 from public.ingredients where household_id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.recipes where household_id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.recipes_to_ingredients where recipe_id = 'b0000000-0000-0000-0000-000000000101'
    union all select 1 from public.meals where household_id = 'd0000000-0000-0000-0000-000000000004'
    union all select 1 from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000004'
  $$,
  'Deleting the last Member deletes every row the Household owns'
);

-- Bob shares Alice's Household and authored one of its Recipes
update public.recipes set user_id = '22222222-2222-2222-2222-222222222222' where id = 'b0000000-0000-0000-0000-000000000001';
create temporary table shared_counts as
select
  (select count(*) from public.ingredients where household_id = 'd0000000-0000-0000-0000-000000000001') as ingredients,
  (select count(*) from public.recipes_to_ingredients ri join public.recipes r on r.id = ri.recipe_id where r.household_id = 'd0000000-0000-0000-0000-000000000001') as recipe_ingredients,
  (select count(*) from public.meals where household_id = 'd0000000-0000-0000-0000-000000000001') as meals,
  (select count(*) from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000001') as shopping_items;

delete from auth.users where id = '22222222-2222-2222-2222-222222222222';

select isnt_empty($$select 1 from public.households where id = 'd0000000-0000-0000-0000-000000000001'$$, 'Deleting one of two Members keeps the Household');
select results_eq(
  $$select user_id from public.household_members where household_id = 'd0000000-0000-0000-0000-000000000001'$$,
  array['11111111-1111-1111-1111-111111111111'::uuid],
  'The other Member stays'
);
select results_eq(
  $$select count(*) from public.recipes where household_id = 'd0000000-0000-0000-0000-000000000001'$$,
  array[3::bigint],
  'The Household keeps its Recipes, the deleted Member''s included'
);
select results_eq(
  $$select count(*) from public.meals where household_id = 'd0000000-0000-0000-0000-000000000001'$$,
  $$select meals from shared_counts$$,
  'The Household keeps its Meals'
);
select results_eq(
  $$select count(*) from public.shopping_items where household_id = 'd0000000-0000-0000-0000-000000000001'$$,
  $$select shopping_items from shared_counts$$,
  'The Household keeps its Shopping items'
);
select results_eq(
  $$
    select
      (select count(*) from public.ingredients where household_id = 'd0000000-0000-0000-0000-000000000001'),
      (select count(*) from public.recipes_to_ingredients ri join public.recipes r on r.id = ri.recipe_id where r.household_id = 'd0000000-0000-0000-0000-000000000001')
  $$,
  $$select ingredients, recipe_ingredients from shared_counts$$,
  'The Household keeps its Ingredients and Recipe ingredients'
);

select * from finish();

rollback;

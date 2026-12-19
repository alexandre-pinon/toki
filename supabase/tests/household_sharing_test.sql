-- Members of one Household share its data. A new user gets an empty Solo household that works.
begin;

select plan(11);

set local role authenticated;

-- Bob shares Alice's Household
select set_config('request.jwt.claims', '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}', true);

select results_eq($$select count(*) from public.recipes$$, array[3::bigint], 'Bob sees the Recipes of his Household');
select results_eq($$select count(*) from public.meals$$, array[2::bigint], 'Bob sees the Meals of his Household');

update public.recipes set name = 'Spaghetti de Bob' where id = 'b0000000-0000-0000-0000-000000000001';
insert into public.shopping_items (name, category, updated_at) values ('café', 'other', now());

select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', true);

select results_eq(
  $$select name from public.recipes where id = 'b0000000-0000-0000-0000-000000000001'$$,
  array['Spaghetti de Bob'],
  'Alice sees the Recipe Bob edited'
);
select results_eq(
  $$select count(*) from public.shopping_items where name = 'café'$$,
  array[1::bigint],
  'Alice sees the Shopping item Bob added'
);

select set_config('request.jwt.claims', '{"sub": "e0000000-0000-0000-0000-00000000dead", "role": "authenticated"}', true);
select throws_ok($$select public.create_solo_household()$$, '42501', null, 'A caller without a user gets no Household');

-- A brand new user
reset role;
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', 'e0000000-0000-0000-0000-000000000009', 'authenticated', 'authenticated', 'new@example.com', '{"full_name": "Nouveau"}', now(), now());
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "e0000000-0000-0000-0000-000000000009", "role": "authenticated"}', true);

select isnt(public.create_solo_household(), null, 'A new user gets a Solo household');
select results_eq($$select public.create_solo_household()$$, $$select public.my_household_id()$$, 'Asking again keeps the same Household');
select is_empty($$select 1 from public.recipes union all select 1 from public.ingredients union all select 1 from public.meals$$, 'The Solo household starts empty');

insert into public.ingredients (id, name, category, updated_at) values ('e1000000-0000-0000-0000-000000000001', 'Farine', 'cereals', now());
insert into public.recipes (id, name, type, servings, instructions, updated_at) values ('e2000000-0000-0000-0000-000000000001', 'Crêpes', 'dessert', 4, '[]', now());
insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at) values ('e2000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001', 250, 'g', now());
insert into public.meals (recipe_id, date, servings, updated_at) values ('e2000000-0000-0000-0000-000000000001', current_date + 1, 4, now());

select results_eq($$select name from public.recipes$$, array['Crêpes'], 'The new user creates a Recipe');
select results_eq($$select count(*) from public.meals$$, array[1::bigint], 'The new user plans a Meal');
select results_eq(
  $$select name from public.upcoming_meals_shopping_items$$,
  array['Farine'],
  'The new user''s Shopping list holds the Meal''s Ingredients'
);

select * from finish();

rollback;

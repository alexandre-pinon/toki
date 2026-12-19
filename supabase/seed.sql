insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
values
  (
    '00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111', 'authenticated', 'authenticated',
    'alice@example.com', extensions.crypt('password123', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}', '{"full_name": "Alice Martin"}', now(), now(),
    '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000', '22222222-2222-2222-2222-222222222222', 'authenticated', 'authenticated',
    'bob@example.com', extensions.crypt('password123', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}', '{"full_name": "Bob Durand"}', now(), now(),
    '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333', 'authenticated', 'authenticated',
    'chloe@example.com', extensions.crypt('password123', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}', '{"full_name": "Chloé Petit"}', now(), now(),
    '', '', '', ''
  ),
  (
    '00000000-0000-0000-0000-000000000000', '44444444-4444-4444-4444-444444444444', 'authenticated', 'authenticated',
    'oscar@example.com', extensions.crypt('password123', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}', '{"full_name": "Oscar Leroy"}', now(), now(),
    '', '', '', ''
  );

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.email like '%@example.com';

-- Alice and Bob share a Household. Chloé is in a Solo household. Oscar is an outsider with his own Recipe.
insert into public.households (id)
values
  ('d0000000-0000-0000-0000-000000000001'),
  ('d0000000-0000-0000-0000-000000000003'),
  ('d0000000-0000-0000-0000-000000000004');

insert into public.household_members (user_id, household_id, name)
values
  ('11111111-1111-1111-1111-111111111111', 'd0000000-0000-0000-0000-000000000001', 'Alice Martin'),
  ('22222222-2222-2222-2222-222222222222', 'd0000000-0000-0000-0000-000000000001', 'Bob Durand'),
  ('33333333-3333-3333-3333-333333333333', 'd0000000-0000-0000-0000-000000000003', 'Chloé Petit'),
  ('44444444-4444-4444-4444-444444444444', 'd0000000-0000-0000-0000-000000000004', 'Oscar Leroy');

-- household_id defaults to the caller's Household, in the meal triggers too, so Alice's rows need her claims.
select set_config('request.jwt.claims', '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}', false);

insert into public.ingredients (id, name, category, tag, updated_at)
values
  ('a0000000-0000-0000-0000-000000000001', 'Spaghetti', 'cereals', 'pasta', now()),
  ('a0000000-0000-0000-0000-000000000002', 'Boeuf haché', 'meat', 'beef', now()),
  ('a0000000-0000-0000-0000-000000000003', 'Tomates concassées', 'condiment', null, now()),
  ('a0000000-0000-0000-0000-000000000004', 'Oignon', 'fruits_vegetables', null, now()),
  ('a0000000-0000-0000-0000-000000000005', 'Filet de poulet', 'meat', 'chicken', now()),
  ('a0000000-0000-0000-0000-000000000006', 'Riz basmati', 'cereals', 'rice', now()),
  ('a0000000-0000-0000-0000-000000000007', 'Lait de coco', 'condiment', null, now()),
  ('a0000000-0000-0000-0000-000000000008', 'Pomme', 'fruits_vegetables', null, now()),
  ('a0000000-0000-0000-0000-000000000009', 'Beurre', 'dairy_products', null, now()),
  ('a0000000-0000-0000-0000-000000000010', 'Pain', 'other', null, now());

insert into public.recipes (id, name, type, preparation_time, cooking_time, servings, instructions, last_time_done, times_done, updated_at)
values
  (
    'b0000000-0000-0000-0000-000000000001', 'Spaghetti bolognaise', 'main', 15, 40, 4,
    '["Faire revenir l''oignon.", "Ajouter le boeuf et le faire dorer.", "Ajouter les tomates et mijoter 30 minutes.", "Cuire les pâtes et servir."]',
    current_date - 10, 3, now()
  ),
  (
    'b0000000-0000-0000-0000-000000000002', 'Poulet coco', 'main', 10, 25, 2,
    '["Couper le poulet en morceaux.", "Le faire dorer puis ajouter le lait de coco.", "Servir avec le riz."]',
    current_date - 3, 1, now()
  ),
  (
    'b0000000-0000-0000-0000-000000000003', 'Tarte aux pommes', 'dessert', 20, 35, 6,
    '["Étaler la pâte.", "Disposer les pommes.", "Cuire 35 minutes à 180 °C."]',
    null, 0, now()
  );

insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at)
values
  ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 400, 'g', now()),
  ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000002', 500, 'g', now()),
  ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000003', 1, 'can', now()),
  ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000004', 1, 'piece', now()),
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000005', 300, 'g', now()),
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000006', 150, 'g', now()),
  ('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000007', 20, 'cl', now()),
  ('b0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000008', 4, 'piece', now()),
  ('b0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000009', 50, 'g', now());

insert into public.meals (id, recipe_id, date, servings, updated_at)
values
  ('c0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', current_date + 1, 4, now()),
  ('c0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000002', current_date + 3, 2, now());

insert into public.shopping_items (name, quantity, unit, category, ingredient_id, updated_at)
values ('Pain', 1, 'piece', 'other', 'a0000000-0000-0000-0000-000000000010', now());

select set_config('request.jwt.claims', '{"sub": "44444444-4444-4444-4444-444444444444", "role": "authenticated"}', false);

insert into public.ingredients (id, name, category, updated_at)
values ('a0000000-0000-0000-0000-000000000101', 'Spaghetti', 'cereals', now());

insert into public.recipes (id, name, type, servings, instructions, updated_at)
values ('b0000000-0000-0000-0000-000000000101', 'Pâtes d''Oscar', 'main', 2, '["Cuire les pâtes."]', now());

insert into public.recipes_to_ingredients (recipe_id, ingredient_id, quantity, unit, updated_at)
values ('b0000000-0000-0000-0000-000000000101', 'a0000000-0000-0000-0000-000000000101', 200, 'g', now());

insert into public.meals (id, recipe_id, date, servings, updated_at)
values ('c0000000-0000-0000-0000-000000000101', 'b0000000-0000-0000-0000-000000000101', current_date + 2, 2, now());

select set_config('request.jwt.claims', '', false);

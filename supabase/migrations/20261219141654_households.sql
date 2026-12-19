drop policy "Enable insert for authenticated users only" on "public"."ingredients";

drop policy "Enable read access for authenticated users only" on "public"."ingredients";

drop policy "Enable update for authenticated users only" on "public"."ingredients";

drop policy "Enable users all operations on their own data only" on "public"."meals";

drop policy "Enable users all operations on their own data only" on "public"."recipes";

drop policy "Enable users all operations on their own data only" on "public"."recipes_to_ingredients";

drop policy "Enable users all operations on their own data only" on "public"."shopping_items";

alter table "public"."ingredients" drop constraint "ingredients_name_normalized_key";

alter table "public"."meals" drop constraint "meal_user_id_fkey";

alter table "public"."recipes" drop constraint "recipes_user_id_fkey";

alter table "public"."shopping_items" drop constraint "shopping_items_user_id_fkey";

drop view if exists "public"."upcoming_meals_shopping_items";

drop index if exists "public"."ingredients_name_normalized_key";


  create table "public"."household_members" (
    "user_id" uuid not null,
    "household_id" uuid not null,
    "name" text,
    "joined_at" timestamp with time zone not null default now()
      );


alter table "public"."household_members" enable row level security;


  create table "public"."households" (
    "id" uuid not null default gen_random_uuid(),
    "created_at" timestamp with time zone not null default now(),
    "updated_at" timestamp with time zone not null default now()
      );


alter table "public"."households" enable row level security;

alter table "public"."ingredients" add column "household_id" uuid;

alter table "public"."meals" add column "household_id" uuid;

alter table "public"."meals" alter column "user_id" drop not null;

alter table "public"."recipes" add column "household_id" uuid;

alter table "public"."recipes" alter column "user_id" drop not null;

alter table "public"."shopping_items" add column "household_id" uuid;

alter table "public"."shopping_items" alter column "user_id" drop not null;

CREATE INDEX household_members_household_id_idx ON public.household_members USING btree (household_id);

CREATE UNIQUE INDEX household_members_pkey ON public.household_members USING btree (user_id);

CREATE UNIQUE INDEX households_pkey ON public.households USING btree (id);

CREATE UNIQUE INDEX ingredients_household_id_name_normalized_key ON public.ingredients USING btree (household_id, name_normalized);

CREATE INDEX meals_household_id_idx ON public.meals USING btree (household_id);

CREATE INDEX recipes_household_id_idx ON public.recipes USING btree (household_id);

CREATE INDEX shopping_items_household_id_idx ON public.shopping_items USING btree (household_id);

alter table "public"."household_members" add constraint "household_members_pkey" PRIMARY KEY using index "household_members_pkey";

alter table "public"."households" add constraint "households_pkey" PRIMARY KEY using index "households_pkey";

alter table "public"."household_members" add constraint "household_members_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."household_members" validate constraint "household_members_household_id_fkey";

alter table "public"."household_members" add constraint "household_members_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."household_members" validate constraint "household_members_user_id_fkey";

alter table "public"."ingredients" add constraint "ingredients_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."ingredients" validate constraint "ingredients_household_id_fkey";

alter table "public"."ingredients" add constraint "ingredients_household_id_name_normalized_key" UNIQUE using index "ingredients_household_id_name_normalized_key";

alter table "public"."meals" add constraint "meals_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."meals" validate constraint "meals_household_id_fkey";

alter table "public"."recipes" add constraint "recipes_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."recipes" validate constraint "recipes_household_id_fkey";

alter table "public"."shopping_items" add constraint "shopping_items_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."shopping_items" validate constraint "shopping_items_household_id_fkey";

alter table "public"."meals" add constraint "meal_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE SET NULL not valid;

alter table "public"."meals" validate constraint "meal_user_id_fkey";

alter table "public"."recipes" add constraint "recipes_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE SET NULL not valid;

alter table "public"."recipes" validate constraint "recipes_user_id_fkey";

alter table "public"."shopping_items" add constraint "shopping_items_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE SET NULL not valid;

alter table "public"."shopping_items" validate constraint "shopping_items_user_id_fkey";

set check_function_bodies = off;

CREATE OR REPLACE FUNCTION public.backfill_households()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  user_rec record;
  household_rec record;
  new_household_id uuid;
begin
  for user_rec in
    select u.id, coalesce(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name') as name
    from auth.users u
    where not exists (select 1 from public.household_members m where m.user_id = u.id)
  loop
    insert into public.households default values returning id into new_household_id;
    insert into public.household_members (user_id, household_id, name)
    values (user_rec.id, new_household_id, user_rec.name);
  end loop;

  update public.recipes r set household_id = m.household_id
  from public.household_members m
  where r.household_id is null and m.user_id = r.user_id;

  update public.meals t set household_id = m.household_id
  from public.household_members m
  where t.household_id is null and m.user_id = t.user_id;

  update public.shopping_items t set household_id = m.household_id
  from public.household_members m
  where t.household_id is null and m.user_id = t.user_id;

  if not exists (select 1 from public.ingredients where household_id is null) then
    return;
  end if;

  -- Repointing Recipe ingredients must not rebuild Shopping items, so their triggers pause.
  alter table public.recipes_to_ingredients disable trigger user;

  for household_rec in select id from public.households loop
    create temporary table ingredient_copies on commit drop as
    select i.id as old_id, gen_random_uuid() as new_id
    from public.ingredients i
    where i.household_id is null;

    insert into public.ingredients (id, household_id, name, name_normalized, category, tag, created_at, updated_at)
    select c.new_id, household_rec.id, i.name, i.name_normalized, i.category, i.tag, i.created_at, i.updated_at
    from public.ingredients i
    join ingredient_copies c on c.old_id = i.id;

    update public.shopping_items t set ingredient_id = c.new_id
    from ingredient_copies c
    where t.ingredient_id = c.old_id and t.household_id = household_rec.id;

    update public.recipes_to_ingredients t set ingredient_id = c.new_id
    from ingredient_copies c, public.recipes r
    where t.ingredient_id = c.old_id and r.id = t.recipe_id and r.household_id = household_rec.id;

    drop table ingredient_copies;
  end loop;

  alter table public.recipes_to_ingredients enable trigger user;

  delete from public.ingredients where household_id is null;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.create_solo_household()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller_id uuid := (select auth.uid());
  new_household_id uuid;
begin
  if caller_id is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtext(caller_id::text));

  select household_id into new_household_id
  from public.household_members
  where user_id = caller_id;

  if new_household_id is not null then
    return new_household_id;
  end if;

  if not exists (select 1 from auth.users where id = caller_id) then
    raise exception 'user not found' using errcode = '42501';
  end if;

  insert into public.households default values returning id into new_household_id;

  insert into public.household_members (user_id, household_id, name)
  select u.id, new_household_id, coalesce(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name')
  from auth.users u
  where u.id = caller_id;

  return new_household_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.my_household_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select household_id from public.household_members where user_id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.create_shopping_items_from_meal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$BEGIN
  -- Use recipe.servings as the multiplier. If recipe.servings IS NULL or 0, default to 1.
  INSERT INTO public.shopping_items (
    household_id,
    user_id,
    name,
    quantity,
    category,
    unit,
    updated_at,
    meal_id,
    meal_date,
    recipe_id,
    ingredient_id
  )
  SELECT
    NEW.household_id,
    NEW.user_id,
    i.name,
    ri.quantity,
    i.category,
    ri.unit,
    NOW(),
    NEW.id AS meal_id,
    NEW.date AS meal_date,
    ri.recipe_id,
    ri.ingredient_id
  FROM public.recipes_to_ingredients ri
  JOIN public.ingredients i ON i.id = ri.ingredient_id
  WHERE ri.recipe_id = NEW.recipe_id;

  RETURN NEW;
END;$function$
;

CREATE OR REPLACE FUNCTION "public"."update_shopping_items_from_meal_date"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$BEGIN
    -- Update shopping_items meal_date for items associated with this meal
    UPDATE public.shopping_items si
    SET meal_date = NEW.date
    WHERE si.meal_id = NEW.id
    AND (
      si.meal_date IS NULL
      OR si.meal_date != NEW.date
    );

    RETURN NEW;
END;$$;

CREATE OR REPLACE FUNCTION "public"."normalize_ingredient_name"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$BEGIN
  NEW.name = btrim(NEW.name);
  NEW.name_normalized = extensions.unaccent('extensions.unaccent', lower(NEW.name));
  RETURN NEW;
END;$$;

-- Hand-written: one Household per existing user, owning all their rows (generic, names no user)
select public.backfill_households();

alter table "public"."ingredients" alter column "household_id" set default public.my_household_id(), alter column "household_id" set not null;

alter table "public"."meals" alter column "household_id" set default public.my_household_id(), alter column "household_id" set not null;

alter table "public"."recipes" alter column "household_id" set default public.my_household_id(), alter column "household_id" set not null;

alter table "public"."shopping_items" alter column "household_id" set default public.my_household_id(), alter column "household_id" set not null;

revoke all on function public.backfill_households() from public, anon, authenticated;

create or replace view "public"."upcoming_meals_shopping_items" with (security_invoker = on) as  WITH normalized_quantities AS (
         SELECT shopping_items.id,
            shopping_items.household_id,
            shopping_items.name,
            shopping_items.category,
            shopping_items.unit,
                CASE
                    WHEN (shopping_items.unit = 'kg'::public.unit_type) THEN (COALESCE(shopping_items.quantity, (0)::numeric) * (1000)::numeric)
                    WHEN (shopping_items.unit = 'l'::public.unit_type) THEN (COALESCE(shopping_items.quantity, (0)::numeric) * (1000)::numeric)
                    WHEN (shopping_items.unit = 'cl'::public.unit_type) THEN (COALESCE(shopping_items.quantity, (0)::numeric) * (10)::numeric)
                    ELSE shopping_items.quantity
                END AS normalized_quantity,
                CASE
                    WHEN (shopping_items.unit = ANY (ARRAY['kg'::public.unit_type, 'g'::public.unit_type])) THEN 'weight'::text
                    WHEN (shopping_items.unit = ANY (ARRAY['l'::public.unit_type, 'cl'::public.unit_type, 'ml'::public.unit_type])) THEN 'volume'::text
                    ELSE NULL::text
                END AS unit_family,
            shopping_items.meal_date,
            shopping_items.checked
           FROM public.shopping_items
          WHERE ((shopping_items.meal_date >= CURRENT_DATE) AND (shopping_items.household_id = public.my_household_id()))
        ), weight_volume_items AS (
         SELECT array_agg(normalized_quantities.id) AS ids,
            normalized_quantities.household_id,
            normalized_quantities.name,
            normalized_quantities.category,
                CASE
                    WHEN (normalized_quantities.unit_family = 'weight'::text) THEN
                    CASE
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (1000)::numeric) THEN 'kg'::public.unit_type
                        ELSE 'g'::public.unit_type
                    END
                    WHEN (normalized_quantities.unit_family = 'volume'::text) THEN
                    CASE
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (1000)::numeric) THEN 'l'::public.unit_type
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (100)::numeric) THEN 'cl'::public.unit_type
                        ELSE 'ml'::public.unit_type
                    END
                    ELSE NULL::public.unit_type
                END AS unit,
                CASE
                    WHEN (normalized_quantities.unit_family = 'weight'::text) THEN
                    CASE
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (1000)::numeric) THEN (sum(normalized_quantities.normalized_quantity) / (1000)::numeric)
                        ELSE sum(normalized_quantities.normalized_quantity)
                    END
                    WHEN (normalized_quantities.unit_family = 'volume'::text) THEN
                    CASE
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (1000)::numeric) THEN (sum(normalized_quantities.normalized_quantity) / (1000)::numeric)
                        WHEN (round(sum(normalized_quantities.normalized_quantity)) >= (100)::numeric) THEN (sum(normalized_quantities.normalized_quantity) / (10)::numeric)
                        ELSE sum(normalized_quantities.normalized_quantity)
                    END
                    ELSE NULL::numeric
                END AS quantity,
            min(normalized_quantities.meal_date) AS earliest_meal_date,
            bool_and(normalized_quantities.checked) AS checked
           FROM normalized_quantities
          WHERE (normalized_quantities.unit_family IS NOT NULL)
          GROUP BY normalized_quantities.household_id, normalized_quantities.name, normalized_quantities.unit_family, normalized_quantities.category
        ), other_items AS (
         SELECT array_agg(normalized_quantities.id) AS ids,
            normalized_quantities.household_id,
            normalized_quantities.name,
            normalized_quantities.category,
            normalized_quantities.unit,
            sum(normalized_quantities.normalized_quantity) AS quantity,
            min(normalized_quantities.meal_date) AS earliest_meal_date,
            bool_and(normalized_quantities.checked) AS checked
           FROM normalized_quantities
          WHERE (normalized_quantities.unit_family IS NULL)
          GROUP BY normalized_quantities.household_id, normalized_quantities.name, normalized_quantities.unit, normalized_quantities.category
        )
 SELECT weight_volume_items.ids,
    weight_volume_items.household_id,
    weight_volume_items.name,
    weight_volume_items.category,
    weight_volume_items.unit,
    weight_volume_items.quantity,
    weight_volume_items.earliest_meal_date AS meal_date,
    weight_volume_items.checked
   FROM weight_volume_items
UNION ALL
 SELECT other_items.ids,
    other_items.household_id,
    other_items.name,
    other_items.category,
    other_items.unit,
    other_items.quantity,
    other_items.earliest_meal_date AS meal_date,
    other_items.checked
   FROM other_items;


CREATE OR REPLACE FUNCTION public.upsert_shopping_items_on_upsert_recipes_to_ingredients()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$declare
  ingredient_name text;
  ingredient_category public.shopping_item_category;
  recipe_servings integer;
  meal_rec record;
begin
  -- Retrieve ingredient name
  select name, category into ingredient_name, ingredient_category
  from public.ingredients
  where id = NEW.ingredient_id;

  select servings into recipe_servings
  from public.recipes
  where id = NEW.recipe_id;

  -- For each upcoming meal that uses this recipe, upsert a shopping item
  for meal_rec in
    select
      m.id as meal_id,
      m.household_id as meal_household_id,
      m.user_id as meal_user_id,
      m.date as meal_date,
      m.servings as meal_servings
    from public.meals m
    where m.recipe_id = NEW.recipe_id
      and m.date >= current_date
  loop
    insert into public.shopping_items (
      household_id,
      user_id,
      name,
      quantity,
      category,
      unit,
      updated_at,
      meal_id,
      meal_date,
      recipe_id,
      ingredient_id
    )
    values (
      meal_rec.meal_household_id,
      meal_rec.meal_user_id,
      ingredient_name,
      case
        when NEW.quantity is not null then NEW.quantity::numeric * (meal_rec.meal_servings::numeric / recipe_servings::numeric)
        else null
      end,
      ingredient_category,
      NEW.unit,
      now(),
      meal_rec.meal_id,
      meal_rec.meal_date,
      NEW.recipe_id,
      NEW.ingredient_id
    )
    on conflict (meal_id, recipe_id, ingredient_id)
    do update set
      quantity = excluded.quantity,
      unit = excluded.unit,
      updated_at = excluded.updated_at,
      checked = case
        when
          excluded.quantity > public.shopping_items.quantity
          or excluded.unit != public.shopping_items.unit
        then false
        else public.shopping_items.checked
      end;
  end loop;

  return NEW;
end;$function$
;

grant delete on table "public"."household_members" to "anon";

grant insert on table "public"."household_members" to "anon";

grant references on table "public"."household_members" to "anon";

grant select on table "public"."household_members" to "anon";

grant trigger on table "public"."household_members" to "anon";

grant truncate on table "public"."household_members" to "anon";

grant update on table "public"."household_members" to "anon";

grant delete on table "public"."household_members" to "authenticated";

grant insert on table "public"."household_members" to "authenticated";

grant references on table "public"."household_members" to "authenticated";

grant select on table "public"."household_members" to "authenticated";

grant trigger on table "public"."household_members" to "authenticated";

grant truncate on table "public"."household_members" to "authenticated";

grant update on table "public"."household_members" to "authenticated";

grant delete on table "public"."household_members" to "service_role";

grant insert on table "public"."household_members" to "service_role";

grant references on table "public"."household_members" to "service_role";

grant select on table "public"."household_members" to "service_role";

grant trigger on table "public"."household_members" to "service_role";

grant truncate on table "public"."household_members" to "service_role";

grant update on table "public"."household_members" to "service_role";

grant delete on table "public"."households" to "anon";

grant insert on table "public"."households" to "anon";

grant references on table "public"."households" to "anon";

grant select on table "public"."households" to "anon";

grant trigger on table "public"."households" to "anon";

grant truncate on table "public"."households" to "anon";

grant update on table "public"."households" to "anon";

grant delete on table "public"."households" to "authenticated";

grant insert on table "public"."households" to "authenticated";

grant references on table "public"."households" to "authenticated";

grant select on table "public"."households" to "authenticated";

grant trigger on table "public"."households" to "authenticated";

grant truncate on table "public"."households" to "authenticated";

grant update on table "public"."households" to "authenticated";

grant delete on table "public"."households" to "service_role";

grant insert on table "public"."households" to "service_role";

grant references on table "public"."households" to "service_role";

grant select on table "public"."households" to "service_role";

grant trigger on table "public"."households" to "service_role";

grant truncate on table "public"."households" to "service_role";

grant update on table "public"."households" to "service_role";


  create policy "Members read their household members"
  on "public"."household_members"
  as permissive
  for select
  to authenticated
using ((household_id = ( SELECT public.my_household_id() AS my_household_id)));



  create policy "Members read their household"
  on "public"."households"
  as permissive
  for select
  to authenticated
using ((id = ( SELECT public.my_household_id() AS my_household_id)));



  create policy "Members access their household data"
  on "public"."ingredients"
  as permissive
  for all
  to authenticated
using ((household_id = ( SELECT public.my_household_id() AS my_household_id)))
with check ((household_id = ( SELECT public.my_household_id() AS my_household_id)));



  create policy "Members access their household data"
  on "public"."meals"
  as permissive
  for all
  to authenticated
using ((household_id = ( SELECT public.my_household_id() AS my_household_id)))
with check (((household_id = ( SELECT public.my_household_id() AS my_household_id)) AND (EXISTS ( SELECT 1
   FROM public.recipes
  WHERE ((recipes.id = meals.recipe_id) AND (recipes.household_id = ( SELECT public.my_household_id() AS my_household_id)))))));



  create policy "Members access their household data"
  on "public"."recipes"
  as permissive
  for all
  to authenticated
using ((household_id = ( SELECT public.my_household_id() AS my_household_id)))
with check ((household_id = ( SELECT public.my_household_id() AS my_household_id)));



  create policy "Members access their household data"
  on "public"."recipes_to_ingredients"
  as permissive
  for all
  to authenticated
using ((EXISTS ( SELECT 1
   FROM public.recipes
  WHERE ((recipes.id = recipes_to_ingredients.recipe_id) AND (recipes.household_id = ( SELECT public.my_household_id() AS my_household_id))))))
with check (((EXISTS ( SELECT 1
   FROM public.recipes
  WHERE ((recipes.id = recipes_to_ingredients.recipe_id) AND (recipes.household_id = ( SELECT public.my_household_id() AS my_household_id))))) AND (EXISTS ( SELECT 1
   FROM public.ingredients
  WHERE ((ingredients.id = recipes_to_ingredients.ingredient_id) AND (ingredients.household_id = ( SELECT public.my_household_id() AS my_household_id)))))));



  create policy "Members access their household data"
  on "public"."shopping_items"
  as permissive
  for all
  to authenticated
using ((household_id = ( SELECT public.my_household_id() AS my_household_id)))
with check ((household_id = ( SELECT public.my_household_id() AS my_household_id)));


drop policy "Allow all operation  authenticated users 1y9pnsc_3" on "storage"."objects";

drop policy "Allow all operation for authenticated users 1y9pnsc_0" on "storage"."objects";

drop policy "Allow all operation for authenticated users 1y9pnsc_1" on "storage"."objects";

drop policy "Allow all operation for authenticated users 1y9pnsc_2" on "storage"."objects";


  create policy "Members delete under their household path"
  on "storage"."objects"
  as permissive
  for delete
  to authenticated
using (((bucket_id = 'toki-images'::text) AND ((storage.foldername(name))[1] = (( SELECT public.my_household_id() AS my_household_id))::text)));



  create policy "Members insert under their household path"
  on "storage"."objects"
  as permissive
  for insert
  to authenticated
with check (((bucket_id = 'toki-images'::text) AND ((storage.foldername(name))[1] = (( SELECT public.my_household_id() AS my_household_id))::text)));



  create policy "Members select under their household path"
  on "storage"."objects"
  as permissive
  for select
  to authenticated
using (((bucket_id = 'toki-images'::text) AND ((storage.foldername(name))[1] = (( SELECT public.my_household_id() AS my_household_id))::text)));



  create policy "Members update under their household path"
  on "storage"."objects"
  as permissive
  for update
  to authenticated
using (((bucket_id = 'toki-images'::text) AND ((storage.foldername(name))[1] = (( SELECT public.my_household_id() AS my_household_id))::text)))
with check (((bucket_id = 'toki-images'::text) AND ((storage.foldername(name))[1] = (( SELECT public.my_household_id() AS my_household_id))::text)));




-- Hand-written: recipe photos stay public for reads (ADR 0004)
insert into storage.buckets (id, name, public)
values ('toki-images', 'toki-images', true)
on conflict (id) do update set public = true;

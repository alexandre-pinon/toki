-- Function to normalize ingredient names for search
CREATE OR REPLACE FUNCTION "public"."normalize_ingredient_name"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$BEGIN
  NEW.name = btrim(NEW.name);
  NEW.name_normalized = extensions.unaccent('extensions.unaccent', lower(NEW.name));
  RETURN NEW;
END;$$;

ALTER FUNCTION "public"."normalize_ingredient_name"() OWNER TO "postgres";

-- Function to create shopping items when a meal is created
CREATE OR REPLACE FUNCTION "public"."create_shopping_items_from_meal"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$BEGIN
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
END;$$;

ALTER FUNCTION "public"."create_shopping_items_from_meal"() OWNER TO "postgres";

-- Function to update shopping items when meal date changes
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

ALTER FUNCTION "public"."update_shopping_items_from_meal_date"() OWNER TO "postgres";

-- Function to update shopping items quantity when meal servings change
CREATE OR REPLACE FUNCTION "public"."update_shopping_items_quantity_from_meal_servings"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$declare
  recipe_servings numeric;
  ratio numeric;
begin
  ratio := new.servings::numeric / old.servings::numeric;

  -- Update quantities for related shopping items where quantity is not null
  update public.shopping_items
     set quantity = quantity * ratio
   where meal_id = new.id
     and quantity is not null;

  -- If servings increased, mark related shopping items as unchecked
  if new.servings > old.servings then
    update public.shopping_items
       set checked = false
     where meal_id = new.id;
  end if;

  return new;
end;$$;

ALTER FUNCTION "public"."update_shopping_items_quantity_from_meal_servings"() OWNER TO "postgres";

-- Function to upsert shopping items when recipe ingredients are added/updated
CREATE OR REPLACE FUNCTION "public"."upsert_shopping_items_on_upsert_recipes_to_ingredients"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$declare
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
end;$$;

ALTER FUNCTION "public"."upsert_shopping_items_on_upsert_recipes_to_ingredients"() OWNER TO "postgres";

-- Function to delete shopping items when recipe ingredient is removed
CREATE OR REPLACE FUNCTION "public"."delete_shopping_item_on_delete_recipes_to_ingredients"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  -- delete any shopping items that reference the deleted recipe/ingredient pair
  delete from public.shopping_items
  where recipe_id = OLD.recipe_id
    and ingredient_id = OLD.ingredient_id;

  return OLD;
end;
$$;

ALTER FUNCTION "public"."delete_shopping_item_on_delete_recipes_to_ingredients"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."create_solo_household"() RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
$$;

ALTER FUNCTION "public"."create_solo_household"() OWNER TO "postgres";

CREATE OR REPLACE FUNCTION "public"."set_my_member_name"("member_name" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  perform public.create_solo_household();

  update public.household_members
  set name = nullif(btrim(member_name), '')
  where user_id = (select auth.uid());
end;
$$;

ALTER FUNCTION "public"."set_my_member_name"("member_name" "text") OWNER TO "postgres";

-- Moves per-user data into Households: one Household per user without one, owning all that user's rows.
-- Ingredients had no owner, so each Household gets its own copy of them and its rows point to that copy.
-- Called by the BOO-73 migration. BOO-75 drops it after the production cutover.
CREATE OR REPLACE FUNCTION "public"."backfill_households"() RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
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
$$;

ALTER FUNCTION "public"."backfill_households"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION "public"."backfill_households"() FROM PUBLIC, "anon", "authenticated";

-- Error codes the app maps to French alerts:
-- TK001 unknown Invite code, TK002 used, TK003 expired, TK004 already a Member, TK005 only Member can't leave.

CREATE OR REPLACE FUNCTION "public"."create_invite_code"() RETURNS "text"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  -- No I, O, 0 or 1: a code is typed by hand
  code_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  caller_household_id uuid := public.my_household_id();
  new_code text;
begin
  if caller_household_id is null then
    raise exception 'no household' using errcode = '42501';
  end if;

  loop
    select string_agg(substr(code_alphabet, 1 + get_byte(random_bytes, position) % length(code_alphabet), 1), '')
    into new_code
    from extensions.gen_random_bytes(6) as random_bytes, generate_series(0, 5) as position;

    insert into public.household_invites (code, household_id, created_by)
    values (new_code, caller_household_id, (select auth.uid()))
    on conflict (code) do nothing;

    exit when found;
  end loop;

  return new_code;
end;
$$;

ALTER FUNCTION "public"."create_invite_code"() OWNER TO "postgres";

-- Moves the caller into the code's Household. A previous Household left without Members is deleted with its data.
CREATE OR REPLACE FUNCTION "public"."join_household"("invite_code" "text") RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  invite public.household_invites;
  previous_household_id uuid;
begin
  if caller_id is null or not exists (select 1 from auth.users where id = caller_id) then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  select * into invite
  from public.household_invites
  where code = upper(btrim(invite_code))
  for update;

  if not found then
    raise exception 'unknown invite code' using errcode = 'TK001';
  end if;
  if invite.used_at is not null then
    raise exception 'invite code already used' using errcode = 'TK002';
  end if;
  if invite.expires_at <= now() then
    raise exception 'invite code expired' using errcode = 'TK003';
  end if;

  select household_id into previous_household_id
  from public.household_members
  where user_id = caller_id
  for update;

  if previous_household_id = invite.household_id then
    raise exception 'already a member' using errcode = 'TK004';
  end if;

  -- Serialises with other Members joining or leaving, so the last one out deletes the Household
  perform 1 from public.households where id = previous_household_id for update;

  update public.household_invites
  set used_by = caller_id, used_at = now()
  where code = invite.code;

  insert into public.household_members (user_id, household_id, name)
  select u.id, invite.household_id, coalesce(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name')
  from auth.users u
  where u.id = caller_id
  on conflict (user_id) do update set household_id = excluded.household_id, joined_at = now();

  if previous_household_id is not null
    and not exists (select 1 from public.household_members where household_id = previous_household_id) then
    delete from public.households where id = previous_household_id;
  end if;

  return invite.household_id;
end;
$$;

ALTER FUNCTION "public"."join_household"("invite_code" "text") OWNER TO "postgres";

-- Moves the caller to a new Solo household. Shared data stays with the old Household.
CREATE OR REPLACE FUNCTION "public"."leave_household"() RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  caller_id uuid := (select auth.uid());
  previous_household_id uuid;
  new_household_id uuid;
begin
  select household_id into previous_household_id
  from public.household_members
  where user_id = caller_id
  for update;

  if previous_household_id is null then
    raise exception 'no household' using errcode = '42501';
  end if;

  perform 1 from public.households where id = previous_household_id for update;

  if not exists (
    select 1 from public.household_members
    where household_id = previous_household_id and user_id <> caller_id
  ) then
    raise exception 'only member' using errcode = 'TK005';
  end if;

  insert into public.households default values returning id into new_household_id;

  update public.household_members
  set household_id = new_household_id, joined_at = now()
  where user_id = caller_id;

  return new_household_id;
end;
$$;

ALTER FUNCTION "public"."leave_household"() OWNER TO "postgres";

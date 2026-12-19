-- GIN index for trigram search on normalized ingredient names
CREATE INDEX "ingredients_name_normalized_gin_trgm" ON "public"."ingredients" USING "gin" ("name_normalized" "extensions"."gin_trgm_ops");

-- One Ingredient per normalized name in each Household
ALTER TABLE ONLY "public"."ingredients"
    ADD CONSTRAINT "ingredients_household_id_name_normalized_key" UNIQUE ("household_id", "name_normalized");

-- Household lookups behind row-level security
CREATE INDEX "household_members_household_id_idx" ON "public"."household_members" USING "btree" ("household_id");
CREATE INDEX "recipes_household_id_idx" ON "public"."recipes" USING "btree" ("household_id");
CREATE INDEX "meals_household_id_idx" ON "public"."meals" USING "btree" ("household_id");
CREATE INDEX "shopping_items_household_id_idx" ON "public"."shopping_items" USING "btree" ("household_id");

-- Unique index for shopping items to prevent duplicates
CREATE UNIQUE INDEX "shopping_items_meal_id_recipe_id_ingredient_id_key" ON "public"."shopping_items" USING "btree" ("meal_id", "recipe_id", "ingredient_id");

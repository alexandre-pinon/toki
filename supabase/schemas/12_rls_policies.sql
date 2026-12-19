-- Enable Row Level Security on all tables
ALTER TABLE "public"."households" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."household_members" ENABLE ROW LEVEL SECURITY;
-- Invite codes have no policy: only create_invite_code and join_household touch them
ALTER TABLE "public"."household_invites" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."ingredients" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."meals" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."recipes" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."recipes_to_ingredients" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."shopping_items" ENABLE ROW LEVEL SECURITY;

-- Households and Members: read your own. Writes go through database functions.
CREATE POLICY "Members read their household"
    ON "public"."households"
    FOR SELECT
    TO "authenticated"
    USING ("id" = (SELECT "public"."my_household_id"()));

CREATE POLICY "Members read their household members"
    ON "public"."household_members"
    FOR SELECT
    TO "authenticated"
    USING ("household_id" = (SELECT "public"."my_household_id"()));

-- Data tables: every row belongs to the caller's Household
CREATE POLICY "Members access their household data"
    ON "public"."ingredients"
    TO "authenticated"
    USING ("household_id" = (SELECT "public"."my_household_id"()))
    WITH CHECK ("household_id" = (SELECT "public"."my_household_id"()));

CREATE POLICY "Members access their household data"
    ON "public"."meals"
    TO "authenticated"
    USING ("household_id" = (SELECT "public"."my_household_id"()))
    WITH CHECK (
        "household_id" = (SELECT "public"."my_household_id"())
        AND EXISTS (
            SELECT 1 FROM "public"."recipes"
            WHERE "recipes"."id" = "meals"."recipe_id"
              AND "recipes"."household_id" = (SELECT "public"."my_household_id"())
        )
    );

CREATE POLICY "Members access their household data"
    ON "public"."recipes"
    TO "authenticated"
    USING ("household_id" = (SELECT "public"."my_household_id"()))
    WITH CHECK ("household_id" = (SELECT "public"."my_household_id"()));

-- Recipe ingredients follow their Recipe, and may only use the Household's own Ingredients
CREATE POLICY "Members access their household data"
    ON "public"."recipes_to_ingredients"
    TO "authenticated"
    USING (EXISTS (
        SELECT 1 FROM "public"."recipes"
        WHERE "recipes"."id" = "recipes_to_ingredients"."recipe_id"
          AND "recipes"."household_id" = (SELECT "public"."my_household_id"())
    ))
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM "public"."recipes"
            WHERE "recipes"."id" = "recipes_to_ingredients"."recipe_id"
              AND "recipes"."household_id" = (SELECT "public"."my_household_id"())
        )
        AND EXISTS (
            SELECT 1 FROM "public"."ingredients"
            WHERE "ingredients"."id" = "recipes_to_ingredients"."ingredient_id"
              AND "ingredients"."household_id" = (SELECT "public"."my_household_id"())
        )
    );

CREATE POLICY "Members access their household data"
    ON "public"."shopping_items"
    TO "authenticated"
    USING ("household_id" = (SELECT "public"."my_household_id"()))
    WITH CHECK ("household_id" = (SELECT "public"."my_household_id"()));

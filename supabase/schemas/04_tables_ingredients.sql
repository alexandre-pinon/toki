-- Ingredients table
CREATE TABLE IF NOT EXISTS "public"."ingredients" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone NOT NULL,
    "category" "public"."shopping_item_category",
    "tag" "public"."ingredient_tag",
    "name_normalized" "text" NOT NULL,
    "household_id" "uuid" DEFAULT "public"."my_household_id"() NOT NULL
);

-- Primary key
ALTER TABLE ONLY "public"."ingredients"
    ADD CONSTRAINT "ingredients_pkey" PRIMARY KEY ("id");

-- Foreign key to households
ALTER TABLE ONLY "public"."ingredients"
    ADD CONSTRAINT "ingredients_household_id_fkey" FOREIGN KEY ("household_id") REFERENCES "public"."households"("id") ON UPDATE CASCADE ON DELETE CASCADE;

-- Owner
ALTER TABLE "public"."ingredients" OWNER TO "postgres";

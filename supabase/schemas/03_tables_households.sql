-- Households own every Recipe, Meal, Ingredient and Shopping item (ADR 0002)
CREATE TABLE IF NOT EXISTS "public"."households" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."households"
    ADD CONSTRAINT "households_pkey" PRIMARY KEY ("id");

ALTER TABLE "public"."households" OWNER TO "postgres";

-- A user is a Member of exactly one Household
CREATE TABLE IF NOT EXISTS "public"."household_members" (
    "user_id" "uuid" NOT NULL,
    "household_id" "uuid" NOT NULL,
    "name" "text",
    "joined_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."household_members"
    ADD CONSTRAINT "household_members_pkey" PRIMARY KEY ("user_id");

ALTER TABLE ONLY "public"."household_members"
    ADD CONSTRAINT "household_members_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "public"."household_members"
    ADD CONSTRAINT "household_members_household_id_fkey" FOREIGN KEY ("household_id") REFERENCES "public"."households"("id") ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE "public"."household_members" OWNER TO "postgres";

-- The caller's Household. Every policy, view and column default goes through it.
CREATE OR REPLACE FUNCTION "public"."my_household_id"() RETURNS "uuid"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select household_id from public.household_members where user_id = (select auth.uid());
$$;

ALTER FUNCTION "public"."my_household_id"() OWNER TO "postgres";

-- An Invite code lets one person join a Household, within 7 days
CREATE TABLE IF NOT EXISTS "public"."household_invites" (
    "code" "text" NOT NULL,
    "household_id" "uuid" NOT NULL,
    "created_by" "uuid",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "expires_at" timestamp with time zone DEFAULT ("now"() + '7 days'::interval) NOT NULL,
    "used_by" "uuid",
    "used_at" timestamp with time zone
);

ALTER TABLE ONLY "public"."household_invites"
    ADD CONSTRAINT "household_invites_pkey" PRIMARY KEY ("code");

ALTER TABLE ONLY "public"."household_invites"
    ADD CONSTRAINT "household_invites_household_id_fkey" FOREIGN KEY ("household_id") REFERENCES "public"."households"("id") ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY "public"."household_invites"
    ADD CONSTRAINT "household_invites_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "auth"."users"("id") ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY "public"."household_invites"
    ADD CONSTRAINT "household_invites_used_by_fkey" FOREIGN KEY ("used_by") REFERENCES "auth"."users"("id") ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE "public"."household_invites" OWNER TO "postgres";

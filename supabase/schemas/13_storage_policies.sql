-- Recipe photos. Public for reads (ADR 0004). Paths are <household id>/recipes/<recipe id>.<ext>.
INSERT INTO "storage"."buckets" ("id", "name", "public")
VALUES ('toki-images', 'toki-images', true)
ON CONFLICT ("id") DO UPDATE SET "public" = true;

-- Members write and delete only under their Household's folder
CREATE POLICY "Members insert under their household path"
ON "storage"."objects"
AS permissive
FOR INSERT
TO authenticated
WITH CHECK (
    "bucket_id" = 'toki-images'::text
    AND ("storage"."foldername"("name"))[1] = (SELECT "public"."my_household_id"())::text
);

CREATE POLICY "Members update under their household path"
ON "storage"."objects"
AS permissive
FOR UPDATE
TO authenticated
USING (
    "bucket_id" = 'toki-images'::text
    AND ("storage"."foldername"("name"))[1] = (SELECT "public"."my_household_id"())::text
)
WITH CHECK (
    "bucket_id" = 'toki-images'::text
    AND ("storage"."foldername"("name"))[1] = (SELECT "public"."my_household_id"())::text
);

CREATE POLICY "Members delete under their household path"
ON "storage"."objects"
AS permissive
FOR DELETE
TO authenticated
USING (
    "bucket_id" = 'toki-images'::text
    AND ("storage"."foldername"("name"))[1] = (SELECT "public"."my_household_id"())::text
);

-- Upsert reads the object first, so Members also select under their own path. Public URLs need no policy.
CREATE POLICY "Members select under their household path"
ON "storage"."objects"
AS permissive
FOR SELECT
TO authenticated
USING (
    "bucket_id" = 'toki-images'::text
    AND ("storage"."foldername"("name"))[1] = (SELECT "public"."my_household_id"())::text
);

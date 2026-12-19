set check_function_bodies = off;

CREATE OR REPLACE FUNCTION public.delete_household_without_members()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  delete from public.households h
  where h.id = old.household_id
    and not exists (select 1 from public.household_members m where m.household_id = old.household_id);
  return old;
end;
$function$
;

revoke all on function public.delete_household_without_members() from public, anon, authenticated;

CREATE TRIGGER delete_household_without_members_trigger AFTER DELETE ON public.household_members FOR EACH ROW EXECUTE FUNCTION public.delete_household_without_members();

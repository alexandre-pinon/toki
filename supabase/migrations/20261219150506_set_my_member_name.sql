set check_function_bodies = off;

CREATE OR REPLACE FUNCTION public.set_my_member_name(member_name text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform public.create_solo_household();

  update public.household_members
  set name = nullif(btrim(member_name), '')
  where user_id = (select auth.uid());
end;
$function$
;

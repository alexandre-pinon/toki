
  create table "public"."household_invites" (
    "code" text not null,
    "household_id" uuid not null,
    "created_by" uuid,
    "created_at" timestamp with time zone not null default now(),
    "expires_at" timestamp with time zone not null default (now() + '7 days'::interval),
    "used_by" uuid,
    "used_at" timestamp with time zone
      );


alter table "public"."household_invites" enable row level security;

CREATE UNIQUE INDEX household_invites_pkey ON public.household_invites USING btree (code);

alter table "public"."household_invites" add constraint "household_invites_pkey" PRIMARY KEY using index "household_invites_pkey";

alter table "public"."household_invites" add constraint "household_invites_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE SET NULL not valid;

alter table "public"."household_invites" validate constraint "household_invites_created_by_fkey";

alter table "public"."household_invites" add constraint "household_invites_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON UPDATE CASCADE ON DELETE CASCADE not valid;

alter table "public"."household_invites" validate constraint "household_invites_household_id_fkey";

alter table "public"."household_invites" add constraint "household_invites_used_by_fkey" FOREIGN KEY (used_by) REFERENCES auth.users(id) ON UPDATE CASCADE ON DELETE SET NULL not valid;

alter table "public"."household_invites" validate constraint "household_invites_used_by_fkey";

set check_function_bodies = off;

CREATE OR REPLACE FUNCTION public.create_invite_code()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$
;

CREATE OR REPLACE FUNCTION public.join_household(invite_code text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$
;

CREATE OR REPLACE FUNCTION public.leave_household()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
$function$
;


grant delete on table "public"."household_invites" to "anon";

grant insert on table "public"."household_invites" to "anon";

grant references on table "public"."household_invites" to "anon";

grant select on table "public"."household_invites" to "anon";

grant trigger on table "public"."household_invites" to "anon";

grant truncate on table "public"."household_invites" to "anon";

grant update on table "public"."household_invites" to "anon";

grant delete on table "public"."household_invites" to "authenticated";

grant insert on table "public"."household_invites" to "authenticated";

grant references on table "public"."household_invites" to "authenticated";

grant select on table "public"."household_invites" to "authenticated";

grant trigger on table "public"."household_invites" to "authenticated";

grant truncate on table "public"."household_invites" to "authenticated";

grant update on table "public"."household_invites" to "authenticated";

grant delete on table "public"."household_invites" to "service_role";

grant insert on table "public"."household_invites" to "service_role";

grant references on table "public"."household_invites" to "service_role";

grant select on table "public"."household_invites" to "service_role";

grant trigger on table "public"."household_invites" to "service_role";

grant truncate on table "public"."household_invites" to "service_role";

grant update on table "public"."household_invites" to "service_role";



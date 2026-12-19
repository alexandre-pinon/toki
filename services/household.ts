import { DBRow, getDbResponseDataOrThrow, supabase } from "@/lib/supabase";
import type { HouseholdMember } from "@/types/household/household-member";
import { HouseholdRuleError } from "@/types/household/household-rule-error";
import { PostgrestError } from "@supabase/supabase-js";

const fromDatabaseToDomain = (dbMember: Pick<DBRow<"household_members">, "user_id" | "name">): HouseholdMember => ({
  userId: dbMember.user_id,
  name: dbMember.name ?? "Sans nom",
});

const rethrowAsHouseholdRuleError = (error: unknown): never => {
  const householdRuleError = error instanceof PostgrestError ? HouseholdRuleError.fromSqlState(error.code) : null;
  throw householdRuleError ?? error;
};

export const ensureHousehold = async (): Promise<void> => {
  getDbResponseDataOrThrow(await supabase.rpc("create_solo_household"));
};

export const getMyHouseholdId = async (): Promise<string> => {
  const householdId = getDbResponseDataOrThrow(await supabase.rpc("my_household_id"));
  if (!householdId) {
    throw new Error("Signed-in user has no Household");
  }
  return householdId;
};

export const setMyMemberName = async (memberName: string): Promise<void> => {
  getDbResponseDataOrThrow(await supabase.rpc("set_my_member_name", { member_name: memberName }));
};

export const getHouseholdMembers = async (): Promise<HouseholdMember[]> => {
  const members = getDbResponseDataOrThrow(
    await supabase.from("household_members").select("user_id, name").order("joined_at"),
  );
  return members.map(fromDatabaseToDomain);
};

export const createInviteCode = async (): Promise<string> => {
  return getDbResponseDataOrThrow(await supabase.rpc("create_invite_code"));
};

export const joinHousehold = async (inviteCode: string): Promise<void> => {
  try {
    getDbResponseDataOrThrow(await supabase.rpc("join_household", { invite_code: inviteCode }));
  } catch (error) {
    rethrowAsHouseholdRuleError(error);
  }
};

export const leaveHousehold = async (): Promise<void> => {
  try {
    getDbResponseDataOrThrow(await supabase.rpc("leave_household"));
  } catch (error) {
    rethrowAsHouseholdRuleError(error);
  }
};

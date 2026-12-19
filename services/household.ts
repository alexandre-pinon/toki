import { getDbResponseDataOrThrow, supabase } from "@/lib/supabase";

export const getOrCreateSoloHouseholdId = async (): Promise<string> => {
  return getDbResponseDataOrThrow(await supabase.rpc("create_solo_household"));
};

export const getMyHouseholdId = async (): Promise<string> => {
  const householdId = getDbResponseDataOrThrow(await supabase.rpc("my_household_id"));
  if (!householdId) {
    throw new Error("Signed-in user has no Household");
  }
  return householdId;
};

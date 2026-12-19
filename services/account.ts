import { NetworkError, supabase } from "@/lib/supabase";
import { FunctionsFetchError, FunctionsRelayError } from "@supabase/supabase-js";

type AppleReauthorization = {
  appleAuthorizationCode: string;
  appleClientId: string;
};

export const deleteMyAccount = async (appleReauthorization?: AppleReauthorization): Promise<void> => {
  const { error } = await supabase.functions.invoke("delete-account", { body: appleReauthorization ?? {} });
  if (!error) {
    return;
  }
  if (error instanceof FunctionsFetchError || error instanceof FunctionsRelayError) {
    throw new NetworkError(error.message);
  }
  throw error;
};

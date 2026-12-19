import Constants from "expo-constants";

type AppProfile = "dev" | "preview" | "prod";

export const appProfile: AppProfile = Constants.expoConfig?.extra?.profile ?? "prod";

export const usesLocalSupabase = appProfile === "dev";
export const offersSeededUserLogin = appProfile === "dev";

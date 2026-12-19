import Constants from "expo-constants";

type AppProfile = "dev" | "preview" | "prod";

const appProfile: AppProfile = Constants.expoConfig?.extra?.profile ?? "prod";

export const usesLocalSupabase = appProfile === "dev";
export const offersSeededUserLogin = appProfile === "dev";

const configuredAppStoreUrl: string | undefined = Constants.expoConfig?.extra?.appStoreUrl;
if (!configuredAppStoreUrl) {
  throw new Error("Missing appStoreUrl in app.config.js extra");
}
export const appStoreUrl = configuredAppStoreUrl;

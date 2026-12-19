import AsyncStorage from "@react-native-async-storage/async-storage";
import { StorageError } from "@supabase/storage-js";
import { createClient, PostgrestError, PostgrestSingleResponse } from "@supabase/supabase-js";
import { usesLocalSupabase } from "./app-profile";
import type { Database } from "./database.types.ts";

const supabaseStartDefaultUrl = "http://127.0.0.1:54321";
const supabaseStartDefaultPublishableKey = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH";

const supabaseUrl = usesLocalSupabase ? supabaseStartDefaultUrl : (process.env.EXPO_PUBLIC_SUPABASE_URL ?? "");
const supabaseAnonKey = usesLocalSupabase
  ? supabaseStartDefaultPublishableKey
  : (process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY ?? "");

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error("Missing Supabase environment variables");
}

export const supabase = createClient<Database>(supabaseUrl, supabaseAnonKey, {
  auth: {
    storage: AsyncStorage,
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
});

export class NetworkError extends Error {
  constructor(message = "Network request failed") {
    super(message);
    this.name = "NetworkError";
  }
}

export const getDbResponseDataOrThrow = <T>(response: PostgrestSingleResponse<T>): T => {
  const { data, error } = response;
  if (error) {
    // Network errors don't have a code, real PostgrestErrors do (e.g., "PGRST116", "42P01")
    if (!error.code) {
      throw new NetworkError(error.message);
    }
    console.warn(error);
    throw new PostgrestError(error);
  }
  return data;
};

type StorageResponse<T> = { data: T; error: null } | { data: null; error: StorageError };
export const getStorageResponseDataOrThrow = <T>(response: StorageResponse<T>): T => {
  const { data, error } = response;
  if (error) {
    console.warn(error);
    throw new StorageError(error.message);
  }
  return data;
};

export type OmitDBTimestamps<T> = Omit<T, "created_at" | "updated_at">;
type DBTables = Database["public"]["Tables"];
export type DBRow<T extends keyof DBTables> = DBTables[T]["Row"];

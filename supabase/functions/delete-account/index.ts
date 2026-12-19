import { createClient, type SupabaseClient, type User } from "npm:@supabase/supabase-js@2";
import { importPKCS8, SignJWT, decodeJwt } from "jsr:@panva/jose@6";

const IMAGE_BUCKET = "toki-images";
const APPLE_AUTH_URL = "https://appleid.apple.com";
const CLIENT_SECRET_LIFETIME_SECONDS = 5 * 60;

type DeleteAccountRequest = {
  appleAuthorizationCode?: string;
  appleClientId?: string;
};

class HttpError extends Error {
  constructor(readonly status: number, message: string) {
    super(message);
  }
}

Deno.serve(deleteCallerAccount);

async function deleteCallerAccount(req: Request): Promise<Response> {
  if (req.method !== "POST") {
    return Response.json({ error: "Method not allowed" }, { status: 405 });
  }

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const user = await requireAuthenticatedCaller(admin, req);
    const body: DeleteAccountRequest = await req.json().catch(() => ({}));

    const appleUserId = user.identities?.find((identity) => identity.provider === "apple")?.identity_data?.sub;
    if (appleUserId) {
      await revokeSignInWithApple(body, appleUserId);
    }

    const householdIdLeftWithoutMembers = await getHouseholdIdIfLastMember(admin, user.id);
    if (householdIdLeftWithoutMembers) {
      await deleteFolderRecursively(admin, householdIdLeftWithoutMembers);
    }

    const { error } = await admin.auth.admin.deleteUser(user.id);
    if (error) {
      throw error;
    }
    return Response.json({ deleted: true });
  } catch (error) {
    if (error instanceof HttpError) {
      return Response.json({ error: error.message }, { status: error.status });
    }
    console.error(error);
    return Response.json({ error: "Account deletion failed" }, { status: 500 });
  }
}

const requireAuthenticatedCaller = async (admin: SupabaseClient, req: Request): Promise<User> => {
  const token = req.headers.get("Authorization")?.match(/^Bearer (.+)$/)?.[1];
  if (!token) {
    throw new HttpError(401, "Missing bearer token");
  }
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) {
    throw new HttpError(401, "Invalid bearer token");
  }
  return data.user;
};

const revokeSignInWithApple = async (body: DeleteAccountRequest, appleUserId: string): Promise<void> => {
  const { appleAuthorizationCode, appleClientId } = body;
  if (!appleAuthorizationCode || !appleClientId) {
    throw new HttpError(400, "Apple users must send a fresh authorization code and their client id");
  }
  const allowedClientIds = (Deno.env.get("APPLE_CLIENT_IDS") ?? "").split(",").map((id) => id.trim());
  if (!allowedClientIds.includes(appleClientId)) {
    throw new HttpError(400, "Unknown Apple client id");
  }

  const clientSecret = await createAppleClientSecret(appleClientId);
  const appleCredentials = { client_id: appleClientId, client_secret: clientSecret };
  const refreshToken = await exchangeAuthorizationCodeForRefreshToken(appleCredentials, appleAuthorizationCode, appleUserId);
  await revokeAppleRefreshToken(appleCredentials, refreshToken);
};

type AppleClientCredentials = { client_id: string; client_secret: string };

const exchangeAuthorizationCodeForRefreshToken = async (
  appleCredentials: AppleClientCredentials,
  appleAuthorizationCode: string,
  appleUserId: string,
): Promise<string> => {
  const response = await postToApple("/auth/token", {
    ...appleCredentials,
    code: appleAuthorizationCode,
    grant_type: "authorization_code",
  });
  const { refresh_token: refreshToken, id_token: idToken } = await response.json();
  if (decodeJwt(idToken).sub !== appleUserId) {
    throw new HttpError(403, "The Apple authorization belongs to another user");
  }
  return refreshToken;
};

const revokeAppleRefreshToken = async (appleCredentials: AppleClientCredentials, refreshToken: string): Promise<void> => {
  await postToApple("/auth/revoke", {
    ...appleCredentials,
    token: refreshToken,
    token_type_hint: "refresh_token",
  });
};

const createAppleClientSecret = async (appleClientId: string): Promise<string> => {
  const privateKey = await importPKCS8(Deno.env.get("APPLE_PRIVATE_KEY")!.replaceAll("\\n", "\n"), "ES256");
  return new SignJWT({})
    .setProtectedHeader({ alg: "ES256", kid: Deno.env.get("APPLE_KEY_ID")! })
    .setIssuer(Deno.env.get("APPLE_TEAM_ID")!)
    .setIssuedAt()
    .setExpirationTime(`${CLIENT_SECRET_LIFETIME_SECONDS}s`)
    .setAudience(APPLE_AUTH_URL)
    .setSubject(appleClientId)
    .sign(privateKey);
};

const postToApple = async (path: string, form: Record<string, string>): Promise<Response> => {
  const response = await fetch(`${APPLE_AUTH_URL}${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(form),
  });
  if (!response.ok) {
    const responseText = await response.text();
    console.error(`Apple ${path} failed`, response.status, responseText);
    throw new HttpError(502, `Apple ${path} failed`);
  }
  return response;
};

const getHouseholdIdIfLastMember = async (admin: SupabaseClient, userId: string): Promise<string | null> => {
  const { data: householdMembership, error } = await admin
    .from("household_members")
    .select("household_id")
    .eq("user_id", userId)
    .maybeSingle();
  if (error) {
    throw error;
  }
  if (!householdMembership) {
    return null;
  }

  const { count: memberCount, error: memberCountError } = await admin
    .from("household_members")
    .select("*", { count: "exact", head: true })
    .eq("household_id", householdMembership.household_id);
  if (memberCountError) {
    throw memberCountError;
  }
  return memberCount === 1 ? householdMembership.household_id : null;
};

const isSubfolder = (entry: { id: string | null }): boolean => entry.id === null;

const deleteFolderRecursively = async (admin: SupabaseClient, folder: string): Promise<void> => {
  const bucket = admin.storage.from(IMAGE_BUCKET);
  const pageSize = 100;
  const files: string[] = [];
  for (let offset = 0; ; offset += pageSize) {
    const { data: entries, error } = await bucket.list(folder, { limit: pageSize, offset });
    if (error) {
      throw error;
    }
    for (const entry of entries) {
      const path = `${folder}/${entry.name}`;
      if (isSubfolder(entry)) {
        await deleteFolderRecursively(admin, path);
      } else {
        files.push(path);
      }
    }
    if (entries.length < pageSize) {
      break;
    }
  }
  if (files.length > 0) {
    const { error } = await bucket.remove(files);
    if (error) {
      throw error;
    }
  }
};

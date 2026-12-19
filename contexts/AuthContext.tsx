import { supabase } from "@/lib/supabase";
import { deleteMyAccount } from "@/services/account";
import { ensureHousehold, setMyMemberName } from "@/services/household";
import { isNetworkError, showNetworkErrorAlert } from "@/utils/network-error";
import { GoogleSignin, statusCodes } from "@react-native-google-signin/google-signin";
import type { Session } from "@supabase/supabase-js";
import * as AppleAuthentication from "expo-apple-authentication";
import Constants from "expo-constants";
import { createContext, useContext, useEffect, useState } from "react";
import { Alert } from "react-native";

type AuthContextType = {
  session: Session | null;
  signInWithApple: () => Promise<void>;
  signInWithGoogle: () => Promise<void>;
  signInWithEmail: (email: string, password: string) => Promise<void>;
  /**
   * Sign out from the app, returns true if successful, false otherwise
   */
  signOut: () => Promise<boolean>;
  /**
   * Resolves false when the user cancels the Apple sheet, and nothing is deleted
   */
  deleteAccount: () => Promise<boolean>;
};

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [authSession, setAuthSession] = useState<Session | null>(null);
  const [session, setSession] = useState<Session | null>(null);

  useEffect(() => {
    if (!authSession) {
      setSession(null);
      return;
    }

    let isCurrent = true;
    ensureHousehold()
      .then(() => {
        if (isCurrent) setSession(authSession);
      })
      .catch((error) => {
        if (!isNetworkError(error)) {
          throw error;
        }
        showNetworkErrorAlert();
      });

    return () => {
      isCurrent = false;
    };
  }, [authSession]);

  useEffect(() => {
    GoogleSignin.configure({
      iosClientId: process.env.EXPO_PUBLIC_GOOGLE_IOS_CLIENT_ID,
    });

    supabase.auth.getSession().then(({ data: { session } }) => {
      setAuthSession(session);
    }).catch((error) => {
      if (!isNetworkError(error)) {
        throw error;
      }
      // Network errors silently ignored (offline banner informs user)
    });

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((_event, session) => {
      setAuthSession(session);
    });

    return () => subscription.unsubscribe();
  }, []);

  const signInWithApple = async () => {
    const credential = await askAppleCredential([
      AppleAuthentication.AppleAuthenticationScope.FULL_NAME,
      AppleAuthentication.AppleAuthenticationScope.EMAIL,
    ]);
    if (!credential) {
      return;
    }
    if (!credential.identityToken) {
      throw new Error("Apple sign in returned no identity token");
    }

    try {
      const { error } = await supabase.auth.signInWithIdToken({ provider: "apple", token: credential.identityToken });
      if (error) {
        throw error;
      }
      const fullNameGivenOnFirstSignIn = credential.fullName ? AppleAuthentication.formatFullName(credential.fullName) : "";
      if (fullNameGivenOnFirstSignIn) {
        await setMyMemberName(fullNameGivenOnFirstSignIn);
      }
    } catch (error) {
      if (!isNetworkError(error)) {
        throw error;
      }
      showNetworkErrorAlert();
    }
  };

  const signInWithGoogle = async () => {
    try {
      await GoogleSignin.hasPlayServices();
      await GoogleSignin.signIn();
      const { idToken } = await GoogleSignin.getTokens();

      if (idToken) {
        const { error } = await supabase.auth.signInWithIdToken({
          provider: "google",
          token: idToken,
        });

        if (error) {
          console.error("Supabase sign in error:", error);
          throw error;
        }
      }
    } catch (error) {
      if (error instanceof Error) {
        if ("code" in error) {
          switch (error.code) {
            case statusCodes.SIGN_IN_CANCELLED:
              console.log("User cancelled the login flow");
              break;
            case statusCodes.IN_PROGRESS:
              console.log("Operation is in progress already");
              break;
            case statusCodes.PLAY_SERVICES_NOT_AVAILABLE:
              console.log("Play services not available or outdated");
              break;
            default:
              console.error("Error during Google sign in:", error);
          }
        } else {
          console.error("Error during Google sign in:", error);
        }
      }
    }
  };

  const signInWithEmail = async (email: string, password: string) => {
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (!error) {
      return;
    }
    if (isNetworkError(error)) {
      showNetworkErrorAlert();
      return;
    }
    if (error.code === "invalid_credentials") {
      Alert.alert("Connexion impossible", "Email ou mot de passe incorrect.");
      return;
    }
    throw error;
  };

  const signOut = async (): Promise<boolean> => {
    try {
      await GoogleSignin.signOut();
      await supabase.auth.signOut();
      return true;
    } catch (error) {
      console.error("Error signing out:", error);
      return false;
    }
  };

  const deleteAccount = async (): Promise<boolean> => {
    const signedInWithApple = session?.user.identities?.some((identity) => identity.provider === "apple") ?? false;
    try {
      if (!signedInWithApple) {
        await deleteMyAccount();
      } else {
        const credential = await askAppleCredential([]);
        if (!credential) {
          return false;
        }
        if (!credential.authorizationCode) {
          throw new Error("Apple sign in returned no authorization code");
        }
        await deleteMyAccount({ appleAuthorizationCode: credential.authorizationCode, appleClientId: getAppleClientId() });
      }
    } catch (error) {
      if (!isNetworkError(error)) {
        throw error;
      }
      showNetworkErrorAlert();
      return false;
    }
    await supabase.auth.signOut({ scope: "local" });
    await GoogleSignin.signOut().catch((error) => console.warn("Google sign out after account deletion failed", error));
    return true;
  };

  return (
    <AuthContext.Provider value={{ session, signInWithApple, signInWithGoogle, signInWithEmail, signOut, deleteAccount }}>
      {children}
    </AuthContext.Provider>
  );
}

const askAppleCredential = async (
  requestedScopes: AppleAuthentication.AppleAuthenticationScope[],
): Promise<AppleAuthentication.AppleAuthenticationCredential | null> => {
  try {
    return await AppleAuthentication.signInAsync({ requestedScopes });
  } catch (error) {
    if (error instanceof Error && "code" in error && error.code === "ERR_REQUEST_CANCELED") {
      return null;
    }
    throw error;
  }
};

const getAppleClientId = (): string => {
  const bundleIdentifier = Constants.expoConfig?.ios?.bundleIdentifier;
  if (!bundleIdentifier) {
    throw new Error("App config has no iOS bundle identifier");
  }
  return bundleIdentifier;
};

export function useAuth() {
  const context = useContext(AuthContext);
  if (context === undefined) {
    throw new Error("useAuth must be used within an AuthProvider");
  }
  return context;
}

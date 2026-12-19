import { supabase } from "@/lib/supabase";
import { ensureHousehold, setMyMemberName } from "@/services/household";
import { isNetworkError, showNetworkErrorAlert } from "@/utils/network-error";
import { GoogleSignin, statusCodes } from "@react-native-google-signin/google-signin";
import type { Session } from "@supabase/supabase-js";
import * as AppleAuthentication from "expo-apple-authentication";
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
    let credential: AppleAuthentication.AppleAuthenticationCredential;
    try {
      credential = await AppleAuthentication.signInAsync({
        requestedScopes: [AppleAuthentication.AppleAuthenticationScope.FULL_NAME, AppleAuthentication.AppleAuthenticationScope.EMAIL],
      });
    } catch (error) {
      if (error instanceof Error && "code" in error && error.code === "ERR_REQUEST_CANCELED") {
        return;
      }
      throw error;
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

  return <AuthContext.Provider value={{ session, signInWithApple, signInWithGoogle, signInWithEmail, signOut }}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (context === undefined) {
    throw new Error("useAuth must be used within an AuthProvider");
  }
  return context;
}

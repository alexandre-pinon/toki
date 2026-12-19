import { ShoppingCartIcon } from "@/components/icons/ShoppingCartIcon";
import { SeededUserLoginForm } from "@/components/SeededUserLoginForm";
import { useAuth } from "@/contexts/AuthContext";
import { useNetwork } from "@/contexts/NetworkContext";
import { offersSeededUserLogin } from "@/lib/app-profile";
import { colors, typography } from "@/theme";
import { Ionicons } from "@expo/vector-icons";
import * as AppleAuthentication from "expo-apple-authentication";
import { Stack } from "expo-router";
import { StyleSheet, Text, TouchableOpacity, View } from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";

export default function AuthScreen() {
  const { signInWithApple, signInWithGoogle } = useAuth();
  const { isConnected, isInternetReachable } = useNetwork();

  const isOffline = !isConnected || !isInternetReachable;

  return (
    <SafeAreaView style={styles.container}>
      <Stack.Screen
        options={{
          title: "Connexion",
          headerTitleStyle: typography.header,
          headerShadowVisible: false,
        }}
      />
      <View style={styles.content}>
        <ShoppingCartIcon style={styles.icon} color={colors.primary} size={64} />
        <Text style={[typography.headlineMedium, styles.title]}>Bienvenue sur Toki</Text>
        <Text style={[typography.bodyLarge, styles.subtitle]}>Connectez-vous pour planifier vos repas et vos courses</Text>
        <View style={[styles.buttons, isOffline && styles.buttonsDisabled]} pointerEvents={isOffline ? "none" : "auto"}>
          <AppleAuthentication.AppleAuthenticationButton
            buttonType={AppleAuthentication.AppleAuthenticationButtonType.CONTINUE}
            buttonStyle={AppleAuthentication.AppleAuthenticationButtonStyle.BLACK}
            cornerRadius={BUTTON_CORNER_RADIUS}
            onPress={signInWithApple}
            accessibilityState={{ disabled: isOffline }}
            style={styles.button}
          />
          <TouchableOpacity
            style={[styles.button, styles.googleButton]}
            onPress={signInWithGoogle}
            accessibilityRole="button"
            accessibilityLabel="Continuer avec Google"
            accessibilityState={{ disabled: isOffline }}
          >
            <Ionicons name="logo-google" size={18} color={colors.black} />
            <Text style={[typography.bodyLarge, styles.googleButtonText]}>Continuer avec Google</Text>
          </TouchableOpacity>
        </View>
        {offersSeededUserLogin && <SeededUserLoginForm />}
      </View>
    </SafeAreaView>
  );
}

const BUTTON_CORNER_RADIUS = 10;

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.white,
  },
  content: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    padding: 24,
  },
  icon: {
    marginBottom: 24,
  },
  title: {
    textAlign: "center",
    marginBottom: 8,
  },
  subtitle: {
    textAlign: "center",
    marginBottom: 32,
    opacity: 0.7,
  },
  buttons: {
    width: "100%",
    gap: 12,
  },
  buttonsDisabled: {
    opacity: 0.5,
  },
  button: {
    width: "100%",
    height: 48,
  },
  googleButton: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 8,
    borderRadius: BUTTON_CORNER_RADIUS,
    borderWidth: 1,
    borderColor: colors.black,
    backgroundColor: colors.white,
  },
  googleButtonText: {
    color: colors.black,
  },
});

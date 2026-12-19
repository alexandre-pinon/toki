import { useAuth } from "@/contexts/AuthContext";
import { colors, typography } from "@/theme";
import { useState } from "react";
import { StyleSheet, Text, TextInput, TouchableOpacity, View } from "react-native";

export function SeededUserLoginForm() {
  const { signInWithEmail } = useAuth();
  const [email, setEmail] = useState("alice@example.com");
  const [password, setPassword] = useState("password123");
  const [isSigningIn, setIsSigningIn] = useState(false);

  const signIn = async () => {
    setIsSigningIn(true);
    try {
      await signInWithEmail(email, password);
    } finally {
      setIsSigningIn(false);
    }
  };

  return (
    <View style={styles.container}>
      <Text style={[typography.subtitle, styles.title]}>Connexion locale (dev)</Text>
      <TextInput
        style={[typography.body, styles.input]}
        value={email}
        onChangeText={setEmail}
        placeholder="Email"
        placeholderTextColor={colors.gray}
        autoCapitalize="none"
        autoCorrect={false}
        keyboardType="email-address"
        accessibilityLabel="Email"
      />
      <TextInput
        style={[typography.body, styles.input]}
        value={password}
        onChangeText={setPassword}
        placeholder="Mot de passe"
        placeholderTextColor={colors.gray}
        secureTextEntry
        accessibilityLabel="Mot de passe"
      />
      <TouchableOpacity
        style={[styles.button, isSigningIn && styles.buttonDisabled]}
        onPress={signIn}
        disabled={isSigningIn}
        accessibilityRole="button"
        accessibilityLabel="Se connecter par email"
      >
        <Text style={[typography.bodyLarge, styles.buttonText]}>Se connecter</Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: "100%",
    marginTop: 32,
    gap: 12,
  },
  title: {
    textAlign: "center",
    color: colors.gray,
  },
  input: {
    borderWidth: 1,
    borderColor: colors.gray200,
    borderRadius: 8,
    paddingHorizontal: 12,
    paddingVertical: 10,
    color: colors.black,
  },
  button: {
    backgroundColor: colors.primary,
    borderRadius: 8,
    paddingVertical: 12,
    alignItems: "center",
  },
  buttonDisabled: {
    opacity: 0.5,
  },
  buttonText: {
    color: colors.white,
  },
});

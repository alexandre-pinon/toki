import { GroceriesIcon } from "@/components/icons/GroceriesIcon";
import { InfoIcon } from "@/components/icons/InfoIcon";
import { LogoutIcon } from "@/components/icons/LogoutIcon";
import { StatisticIcon } from "@/components/icons/StatisticIcon";
import { ProfileMenuItem } from "@/components/ProfileMenuItem";
import { LoadingOverlay } from "@/components/LoadingOverlay";
import { useAuth } from "@/contexts/AuthContext";
import { colors, typography } from "@/theme";
import { isNetworkError, showNetworkErrorAlert } from "@/utils/network-error";
import { Ionicons } from "@expo/vector-icons";
import { Image } from "expo-image";
import { router, Stack } from "expo-router";
import { openBrowserAsync } from "expo-web-browser";
import { useState } from "react";
import { Alert, StyleSheet, View } from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";

const PUBLIC_SUPPORT_PAGE_URL = "https://relieved-gum-0bb.notion.site/Toki-Aide-et-support-43b47e6c635f8164a373c21b48148152";
const PUBLIC_PRIVACY_POLICY_PAGE_URL = "https://relieved-gum-0bb.notion.site/Toki-Confidentialit-43b47e6c635f81a39146c1656bbdeea3";

export default function ProfileScreen() {
  const { signOut, deleteAccount } = useAuth();
  const [isDeletingAccount, setIsDeletingAccount] = useState(false);

  const handleLogout = async () => {
    const success = await signOut();
    if (success) {
      router.replace("/auth");
      Image.clearDiskCache();
    }
  };

  const confirmAccountDeletion = () => {
    Alert.alert(
      "Supprimer mon compte",
      "Votre compte sera supprimé définitivement. Si vous êtes le dernier membre de votre foyer, ses recettes, repas, ingrédients, liste de courses et photos le seront aussi.",
      [
        { text: "Annuler", style: "cancel" },
        { text: "Supprimer", style: "destructive", onPress: handleAccountDeletion },
      ],
    );
  };

  const handleAccountDeletion = async () => {
    setIsDeletingAccount(true);
    try {
      const deleted = await deleteAccount();
      if (deleted) {
        router.replace("/auth");
        Image.clearDiskCache();
      }
    } catch (error) {
      if (!isNetworkError(error)) {
        Alert.alert("Suppression impossible", "Votre compte n'a pas pu être supprimé. Réessayez plus tard.");
        console.error(error);
        return;
      }
      showNetworkErrorAlert();
    } finally {
      setIsDeletingAccount(false);
    }
  };

  return (
    <View style={styles.root}>
      <Stack.Screen
        options={{
          headerTitleStyle: typography.header,
          headerShadowVisible: false,
        }}
      />
      <SafeAreaView style={styles.container}>
        <ProfileMenuItem
          icon={InfoIcon}
          title="Informations"
          onPress={() => router.push("/profile/infos")}
          showBorder
        />
        <ProfileMenuItem
          icon={GroceriesIcon}
          title="Ingrédients"
          onPress={() => router.push("/profile/ingredients")}
          showBorder
        />
        <ProfileMenuItem
          icon={StatisticIcon}
          title="Statistiques"
          onPress={() => router.push("/profile/statistics")}
          showBorder
        />
        <ProfileMenuItem
          icon={SupportIcon}
          title="Aide et support"
          onPress={() => openBrowserAsync(PUBLIC_SUPPORT_PAGE_URL)}
          showBorder
        />
        <ProfileMenuItem
          icon={PrivacyIcon}
          title="Confidentialité"
          onPress={() => openBrowserAsync(PUBLIC_PRIVACY_POLICY_PAGE_URL)}
          showBorder
        />
        <ProfileMenuItem
          icon={LogoutIcon}
          title="Déconnexion"
          onPress={handleLogout}
          showChevron={false}
          showBorder
        />
        <ProfileMenuItem
          icon={DeleteAccountIcon}
          title="Supprimer mon compte"
          onPress={confirmAccountDeletion}
          showChevron={false}
          showBorder={false}
        />
      </SafeAreaView>
      <LoadingOverlay visible={isDeletingAccount} />
    </View>
  );
}

function SupportIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="help-circle-outline" color={color} size={size} />;
}

function PrivacyIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="shield-checkmark-outline" color={color} size={size} />;
}

function DeleteAccountIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="trash-outline" color={color} size={size} />;
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: colors.white,
  },
  container: {
    flex: 1,
  },
});

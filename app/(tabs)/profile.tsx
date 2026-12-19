import { GroceriesIcon } from "@/components/icons/GroceriesIcon";
import { InfoIcon } from "@/components/icons/InfoIcon";
import { LogoutIcon } from "@/components/icons/LogoutIcon";
import { StatisticIcon } from "@/components/icons/StatisticIcon";
import { HouseholdMemberList } from "@/components/HouseholdMemberList";
import { ProfileMenuItem } from "@/components/ProfileMenuItem";
import { useAuth } from "@/contexts/AuthContext";
import { useRefetchHouseholdData } from "@/hooks/use-refetch-household-data";
import { appStoreUrl } from "@/lib/app-profile";
import { createInviteCode, getHouseholdMembers, joinHousehold, leaveHousehold } from "@/services/household";
import type { HouseholdMember } from "@/types/household/household-member";
import { HouseholdRuleError } from "@/types/household/household-rule-error";
import { rethrowUnlessNetworkError, showNetworkErrorAlert } from "@/utils/network-error";
import { colors, typography } from "@/theme";
import { Ionicons } from "@expo/vector-icons";
import { useBottomTabBarHeight } from "@react-navigation/bottom-tabs";
import { Image } from "expo-image";
import { router, Stack, useFocusEffect } from "expo-router";
import { openBrowserAsync } from "expo-web-browser";
import { useCallback, useState } from "react";
import { Alert, ScrollView, Share, StyleSheet, View } from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";

const PUBLIC_SUPPORT_PAGE_URL = "https://relieved-gum-0bb.notion.site/Toki-Aide-et-support-43b47e6c635f8164a373c21b48148152";
const PUBLIC_PRIVACY_POLICY_PAGE_URL = "https://relieved-gum-0bb.notion.site/Toki-Confidentialit-43b47e6c635f81a39146c1656bbdeea3";

export default function ProfileScreen() {
  const { signOut } = useAuth();
  const refetchHouseholdData = useRefetchHouseholdData();
  const [householdMembers, setHouseholdMembers] = useState<HouseholdMember[]>([]);
  const tabBarHeight = useBottomTabBarHeight();

  const loadHouseholdMembers = useCallback(async () => {
    try {
      const members = await getHouseholdMembers();
      setHouseholdMembers(members);
    } catch (error) {
      rethrowUnlessNetworkError(error);
    }
  }, []);

  useFocusEffect(
    useCallback(() => {
      loadHouseholdMembers();
    }, [loadHouseholdMembers]),
  );

  const alertHouseholdError = (error: unknown) => {
    if (error instanceof HouseholdRuleError) {
      Alert.alert("Foyer", error.message);
      return;
    }
    rethrowUnlessNetworkError(error);
    showNetworkErrorAlert();
  };

  const runHouseholdChange = async (householdChange: () => Promise<void>) => {
    try {
      await householdChange();
      await Promise.all([loadHouseholdMembers(), refetchHouseholdData()]);
    } catch (error) {
      alertHouseholdError(error);
    }
  };

  const confirmThenRunHouseholdChange = (
    { title, message, confirmLabel }: { title: string; message: string; confirmLabel: string },
    householdChange: () => Promise<void>,
  ) => {
    Alert.alert(title, message, [
      { text: "Annuler", style: "cancel" },
      { text: confirmLabel, style: "destructive", onPress: () => runHouseholdChange(householdChange) },
    ]);
  };

  const handleInvite = async () => {
    try {
      const inviteCode = await createInviteCode();
      await Share.share({
        message: `Rejoins mon foyer sur Toki ! Installe l'app : ${appStoreUrl}\nPuis, dans Profil > Rejoindre un foyer, saisis le code ${inviteCode} (valable 7 jours).`,
      });
    } catch (error) {
      alertHouseholdError(error);
    }
  };

  const askThenJoinHousehold = async (inviteCode: string) => {
    try {
      const freshMembers = await getHouseholdMembers();
      const joinDeletesCurrentHousehold = freshMembers.length <= 1;
      if (!joinDeletesCurrentHousehold) {
        runHouseholdChange(() => joinHousehold(inviteCode));
        return;
      }
      confirmThenRunHouseholdChange(
        {
          title: "Supprimer votre foyer ?",
          message:
            "Vous êtes le seul membre de votre foyer actuel. Il sera supprimé avec toutes ses recettes, repas, ingrédients et courses.",
          confirmLabel: "Rejoindre",
        },
        () => joinHousehold(inviteCode),
      );
    } catch (error) {
      alertHouseholdError(error);
    }
  };

  const handleJoin = () => {
    Alert.prompt(
      "Rejoindre un foyer",
      "Saisissez le code reçu.",
      [
        { text: "Annuler", style: "cancel" },
        {
          text: "Valider",
          onPress: (inviteCode?: string) => inviteCode?.trim() && askThenJoinHousehold(inviteCode),
        },
      ],
      "plain-text",
      "",
      "default",
    );
  };

  const handleLeave = async () => {
    try {
      const freshMembers = await getHouseholdMembers();
      const isOnlyMember = freshMembers.length <= 1;
      if (isOnlyMember) {
        runHouseholdChange(leaveHousehold);
        return;
      }
      confirmThenRunHouseholdChange(
        {
          title: "Quitter le foyer ?",
          message: "Vous repartirez avec un foyer vide. Les données partagées restent aux autres membres.",
          confirmLabel: "Quitter",
        },
        leaveHousehold,
      );
    } catch (error) {
      alertHouseholdError(error);
    }
  };

  const handleLogout = async () => {
    const success = await signOut();
    if (success) {
      router.replace("/auth");
      Image.clearDiskCache();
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
      <SafeAreaView style={styles.container} edges={["left", "right"]}>
        <ScrollView contentContainerStyle={{ paddingBottom: tabBarHeight }}>
          <HouseholdMemberList members={householdMembers} />
          <ProfileMenuItem icon={InviteIcon} title="Inviter" onPress={handleInvite} showBorder />
          <ProfileMenuItem icon={JoinIcon} title="Rejoindre un foyer" onPress={handleJoin} showBorder />
          <ProfileMenuItem icon={LeaveIcon} title="Quitter le foyer" onPress={handleLeave} showBorder />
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
            showBorder={false}
          />
        </ScrollView>
      </SafeAreaView>
    </View>
  );
}

function InviteIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="person-add-outline" color={color} size={size} />;
}

function JoinIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="enter-outline" color={color} size={size} />;
}

function LeaveIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="exit-outline" color={color} size={size} />;
}

function SupportIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="help-circle-outline" color={color} size={size} />;
}

function PrivacyIcon({ color, size }: { color: string; size: number }) {
  return <Ionicons name="shield-checkmark-outline" color={color} size={size} />;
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

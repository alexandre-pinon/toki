import { colors, typography } from "@/theme";
import type { HouseholdMember } from "@/types/household/household-member";
import { StyleSheet, Text, View } from "react-native";

export function HouseholdMemberList({ members }: { members: HouseholdMember[] }) {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Mon foyer</Text>
      {members.map((member) => (
        <Text key={member.userId} style={styles.member}>
          {member.name ?? "Sans nom"}
        </Text>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    paddingVertical: 16,
    paddingHorizontal: 20,
    gap: 4,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.gray300,
  },
  title: {
    ...typography.subtitle,
    color: colors.gray,
  },
  member: {
    ...typography.body,
  },
});

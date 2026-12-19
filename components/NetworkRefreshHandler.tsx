import { useNetwork } from "@/contexts/NetworkContext";
import { useRefetchHouseholdData } from "@/hooks/use-refetch-household-data";
import { useEffect, useRef } from "react";

export function NetworkRefreshHandler() {
  const { userJustReconnected } = useNetwork();
  const refetchHouseholdData = useRefetchHouseholdData();
  const hasRefreshed = useRef(false);

  useEffect(() => {
    // Refresh all data when reconnected (only once per reconnection)
    if (userJustReconnected && !hasRefreshed.current) {
      hasRefreshed.current = true;
      refetchHouseholdData();
    }

    // Reset the flag when banner goes away
    if (!userJustReconnected) {
      hasRefreshed.current = false;
    }
  }, [userJustReconnected, refetchHouseholdData]);

  return null;
}

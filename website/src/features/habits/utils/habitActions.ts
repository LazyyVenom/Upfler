import { getApiError } from "@/core/api/errors";
import { announceRewardsAndSyncXp } from "@/features/gamification/store/rewardStore";
import { useToastStore } from "@/shared/store/toastStore";
import type { HabitLogPayload } from "../services/habitLogsApi";
import type { TakeHabitPayload } from "../services/habitsApi";
import { useUserHabitDataStore, type HabitLabel } from "../store/userHabitProgressStore";

async function withRetry(action: () => Promise<void>, failure: string): Promise<void> {
  try {
    await action();
  } catch (err) {
    useToastStore.getState().push({
      text: getApiError(err, failure),
      action: { label: "Try again", onClick: () => void withRetry(action, failure) },
    });
  }
}

export function logHabitNow(payload: Omit<HabitLogPayload, "client_request_id">): void {
  const request = { ...payload, client_request_id: crypto.randomUUID() };
  void withRetry(async () => {
    const response = await useUserHabitDataStore.getState().logHabit(request);
    announceRewardsAndSyncXp(response.rewards);
  }, "Could not log habit");
}

export function saveHabitNow(
  payload: TakeHabitPayload,
  label: HabitLabel,
  onSaved?: () => void,
): void {
  void withRetry(async () => {
    await useUserHabitDataStore.getState().saveHabit(payload, label);
    onSaved?.();
  }, "Could not save habit");
}

export function removeHabitNow(templateId: string): void {
  void withRetry(
    () => useUserHabitDataStore.getState().removeHabit(templateId),
    "Could not remove habit",
  );
}

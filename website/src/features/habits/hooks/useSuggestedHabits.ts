import { useEffect, useState } from "react";
import { fetchSuggestedHabits, type SuggestedHabit } from "@/features/habits/services/habitsApi";

export function useSuggestedHabits(enabled: boolean, size: number): SuggestedHabit[] {
  const [habits, setHabits] = useState<SuggestedHabit[]>([]);

  useEffect(() => {
    if (!enabled) return;
    let cancelled = false;
    fetchSuggestedHabits(size)
      .then((items) => {
        if (!cancelled) setHabits(items);
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [enabled, size]);

  return habits;
}

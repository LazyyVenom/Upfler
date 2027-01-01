import { useEffect } from "react";
import { useNavigate } from "react-router-dom";
import { useSuggestedHabits } from "@/features/habits/hooks/useSuggestedHabits";
import { useUserHabitDataStore } from "@/features/habits/store/userHabitProgressStore";
import SuggestedHabitsCard from "./SuggestedHabitsCard";

const FIRST_HABIT_COUNT = 4;

function FirstHabitCard() {
  const navigate = useNavigate();
  const isEmpty = useUserHabitDataStore((s) => s.loaded && !s.error && s.user_habits.length === 0);
  const ensureUserHabit = useUserHabitDataStore((s) => s.ensureUserHabit);
  const habits = useSuggestedHabits(isEmpty, FIRST_HABIT_COUNT);

  useEffect(() => {
    void ensureUserHabit();
  }, [ensureUserHabit]);

  if (habits.length === 0) return null;

  return (
    <SuggestedHabitsCard
      title="Pick your first habit"
      habits={habits}
      source="home"
      className="p-4 rounded-2xl border border-ui-border bg-ui-surface-raised shadow-2xs"
      onAdded={(templateId) => navigate(`/habits?highlight=${templateId}`)}
    />
  );
}

export default FirstHabitCard;

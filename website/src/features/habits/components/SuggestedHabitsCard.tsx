import { Link } from "react-router-dom";
import type { SuggestedHabit } from "@/features/habits/services/habitsApi";
import AddHabitButton from "./AddHabitButton";
import { HabitTemplateSmall } from "./HabitsRightSection";

interface SuggestedHabitsCardProps {
  title: string;
  habits: SuggestedHabit[];
  source: "feed" | "home";
  className: string;
  onAdded?: (templateId: string) => void;
}

function SuggestedHabitsCard({
  title,
  habits,
  source,
  className,
  onAdded,
}: SuggestedHabitsCardProps) {
  return (
    <section className={`flex flex-col gap-1.5 ${className}`}>
      <div className="flex items-center justify-between gap-3">
        <h2 className="text-base font-bold text-ui-text-heading">{title}</h2>
        <Link
          to="/habits"
          className="shrink-0 py-2 text-xs font-semibold text-ui-text-muted hover:text-ui-text transition-colors"
        >
          See all
        </Link>
      </div>
      <div className="flex flex-col divide-y divide-ui-border/60 lg:divide-y-0 lg:gap-1.5">
        {habits.map((habit) => (
          <HabitTemplateSmall
            key={habit.id}
            template_id={habit.id}
            name={habit.name}
            category={habit.category_name}
            people={habit.people_count}
            note={habit.reason ?? undefined}
            actions={
              <AddHabitButton
                source={source}
                habit={{
                  template_id: habit.id,
                  name: habit.name,
                  unit_abbreviation: habit.unit_abbreviation,
                }}
                onAdded={onAdded && (() => onAdded(habit.id))}
              />
            }
          />
        ))}
      </div>
    </section>
  );
}

export default SuggestedHabitsCard;

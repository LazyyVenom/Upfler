import { useEffect, useMemo, useState, type KeyboardEvent } from "react";
import { FaLock, FaPlus } from "react-icons/fa";
import { listHabitLogs, type HabitLogListItem } from "@/features/habits/services/habitLogsApi";
import { useUserHabitDataStore } from "@/features/habits/store/userHabitProgressStore";
import { useGoalsStore } from "@/features/goals/store/goalsStore";
import { useLearningsStore } from "@/features/learnings/store/learningsStore";
import { useTasksStore } from "@/features/tasks/store/tasksStore";
import { profileDateKey } from "@/features/profile/utils/profileDate";
import { shiftDateKey } from "@/shared/utils/date";
import type { PostAudience } from "../types/feed";
import {
  canAttach,
  isNarrower,
  libraryItems,
  newLearningItem,
  shareableFirst,
  type ComposerItem,
} from "../utils/composer";
import AttachmentIcon from "./AttachmentIcon";

const MAX_RESULTS = 20;
const LEARNING_TITLE_MAX = 200;

interface AttachmentSearchProps {
  audience: PostAudience;
  exclude: ReadonlySet<string>;
  onPick: (item: ComposerItem) => void;
}

export default function AttachmentSearch({ audience, exclude, onPick }: AttachmentSearchProps) {
  const [query, setQuery] = useState("");
  const [logs, setLogs] = useState<HabitLogListItem[]>([]);
  const habits = useUserHabitDataStore((s) => s.user_habits);
  const goals = useGoalsStore((s) => s.goals);
  const ensureGoals = useGoalsStore((s) => s.ensureGoals);
  const tasks = useTasksStore((s) => s.tasks);
  const ensureTasks = useTasksStore((s) => s.ensureTasks);
  const learnings = useLearningsStore((s) => s.learnings);
  const fetchLearnings = useLearningsStore((s) => s.fetchLearnings);

  useEffect(() => {
    let cancelled = false;
    void ensureGoals();
    void ensureTasks();
    void fetchLearnings();
    const today = profileDateKey();
    listHabitLogs({ from_date: shiftDateKey(today, -6), to_date: today })
      .then((found) => {
        if (!cancelled) setLogs(found);
      })
      .catch(() => {});
    return () => {
      cancelled = true;
    };
  }, [ensureGoals, ensureTasks, fetchLearnings]);

  const text = query.trim();
  const results = useMemo(
    () =>
      shareableFirst(
        libraryItems({ logs, habits, learnings, tasks, goals }).filter(
          (item) =>
            !exclude.has(item.key) &&
            canAttach(item, audience) &&
            item.label.toLowerCase().includes(text.toLowerCase()),
        ),
        audience,
      ).slice(0, MAX_RESULTS),
    [logs, habits, learnings, tasks, goals, exclude, audience, text],
  );

  const handleKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key !== "Enter") return;
    event.preventDefault();
    if (results.length > 0) onPick(results[0]);
    else if (text) onPick(newLearningItem(text));
  };

  const row =
    "w-full flex items-center gap-2.5 px-3 py-2.5 rounded-lg text-sm text-left text-ui-text hover:bg-ui-hover transition-colors cursor-pointer";

  return (
    <div className="rounded-xl border border-ui-border bg-ui-surface-raised p-1.5">
      <input
        autoFocus
        type="text"
        value={query}
        maxLength={LEARNING_TITLE_MAX}
        onChange={(event) => setQuery(event.target.value)}
        onKeyDown={handleKeyDown}
        placeholder="Search, or type something you learned"
        aria-label="Search your progress"
        className="w-full px-3 py-2 text-sm bg-transparent text-ui-text placeholder:text-ui-text-muted focus:outline-hidden"
      />
      <div className="max-h-52 overflow-y-auto overscroll-contain">
        {results.map((item) => (
          <button key={item.key} type="button" onClick={() => onPick(item)} className={row}>
            <AttachmentIcon type={item.input.attachment_type} />
            <span className="min-w-0 flex-1 truncate">{item.label}</span>
            {isNarrower(item, audience) && (
              <FaLock size={10} className="shrink-0 text-ui-text-muted" title="Not public" />
            )}
            <span className="shrink-0 text-xs text-ui-text-muted">{item.detail}</span>
          </button>
        ))}
        {text && (
          <button type="button" onClick={() => onPick(newLearningItem(text))} className={row}>
            <FaPlus size={11} className="shrink-0 text-ui-text-muted" />
            <span className="min-w-0 flex-1 truncate">New learning: {text}</span>
          </button>
        )}
      </div>
    </div>
  );
}

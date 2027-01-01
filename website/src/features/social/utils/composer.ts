import type { LearningItem } from "@/features/learnings/services/learningsApi";
import type { HabitLogListItem } from "@/features/habits/services/habitLogsApi";
import { PublishingType } from "@/shared/types/publishing_types";
import { formatAmount } from "@/shared/utils/number";
import { unitLabel } from "@/shared/utils/plural";
import type {
  CreateAttachmentInput,
  PostAttachment,
  PostAudience,
  PostSuggestion,
  SnapshotData,
} from "../types/feed";

export const MAX_ATTACHMENTS = 10;

const RANK: Record<PublishingType, number> = {
  [PublishingType.PRIVATE]: 0,
  [PublishingType.FRIENDS]: 1,
  [PublishingType.PUBLIC]: 2,
};

export interface ComposerItem {
  key: string;
  input: CreateAttachmentInput;
  publishingType: PublishingType;
  automatic: boolean;
  today: boolean;
  label: string;
  detail: string;
}

export type ComposerChoices = Record<string, boolean>;

const ID_FIELD = {
  HABIT_LOG: "habit_log_id",
  LEARNING: "learning_id",
  GOAL: "goal_id",
  TASK: "task_id",
} as const;

function amount(snapshot: SnapshotData): string {
  const value = snapshot.logged_value ?? 0;
  const target = snapshot.target_value ?? 0;
  if (target > 0) {
    return `${formatAmount(value)}/${formatAmount(target)} ${unitLabel(target, snapshot.unit)}`.trim();
  }
  return `${formatAmount(value)} ${unitLabel(value, snapshot.unit)}`.trim();
}

export function composerItem(
  type: PostAttachment["attachment_type"],
  id: string,
  snapshot: SnapshotData,
  publishingType: PublishingType,
  extra: Partial<Pick<ComposerItem, "automatic" | "today" | "detail">> = {},
): ComposerItem {
  const isLog = type === "HABIT_LOG";
  return {
    key: `${type}:${id}`,
    input: { attachment_type: type, [ID_FIELD[type]]: id, snapshot_data: snapshot },
    publishingType,
    automatic: false,
    today: false,
    label: (isLog ? snapshot.habit_name : snapshot.title) ?? "",
    detail: isLog ? amount(snapshot) : "",
    ...extra,
  };
}

export function suggestionItem(suggestion: PostSuggestion): ComposerItem {
  return composerItem(
    suggestion.attachment_type,
    suggestion.id,
    suggestion.snapshot_data,
    suggestion.publishing_type,
    {
      automatic: suggestion.attachment_type === "HABIT_LOG" && !suggestion.already_posted,
      today: true,
    },
  );
}

export function newLearningItem(title: string): ComposerItem {
  return {
    key: `NEW:${title}`,
    input: {
      attachment_type: "LEARNING",
      new_learning: { title },
      snapshot_data: { title },
    },
    publishingType: PublishingType.PUBLIC,
    automatic: false,
    today: false,
    label: title,
    detail: "",
  };
}

export function isNarrower(item: ComposerItem, audience: PostAudience): boolean {
  return RANK[item.publishingType] < RANK[audience];
}

export function shareableFirst(items: ComposerItem[], audience: PostAudience): ComposerItem[] {
  return [
    ...items.filter((item) => !isNarrower(item, audience)),
    ...items.filter((item) => isNarrower(item, audience)),
  ];
}

export function canAttach(item: ComposerItem, audience: PostAudience): boolean {
  return item.input.attachment_type !== "LEARNING" || !isNarrower(item, audience);
}

export function selectedItems(
  items: ComposerItem[],
  choices: ComposerChoices,
  audience: PostAudience,
): ComposerItem[] {
  return items
    .filter(
      (item) =>
        canAttach(item, audience) &&
        (choices[item.key] ?? (item.automatic && !isNarrower(item, audience))),
    )
    .slice(0, MAX_ATTACHMENTS);
}

export function choicesForAudience(
  items: ComposerItem[],
  choices: ComposerChoices,
  audience: PostAudience,
): ComposerChoices {
  const hidden = new Set(items.filter((item) => isNarrower(item, audience)).map((i) => i.key));
  return Object.fromEntries(
    Object.entries(choices).filter(([key, chosen]) => !chosen || !hidden.has(key)),
  );
}

interface Library {
  logs: HabitLogListItem[];
  habits: {
    template_id: string;
    name: string;
    target_value: number;
    unit_abbreviation?: string | null;
    publishing_type?: PublishingType | null;
  }[];
  learnings: LearningItem[];
  tasks: {
    id: string;
    title: string;
    completed?: boolean;
    publishing_type?: PublishingType | null;
  }[];
  goals: { id: string; title: string; publishing_type?: PublishingType | null }[];
}

export function libraryItems(library: Library): ComposerItem[] {
  const habits = new Map(library.habits.map((habit) => [habit.template_id, habit]));
  const shared = (type?: PublishingType | null) => type ?? PublishingType.PRIVATE;
  return [
    ...library.logs.flatMap((log) => {
      const habit = habits.get(log.template_id);
      if (!habit || log.value <= 0) return [];
      const snapshot = {
        habit_id: log.template_id,
        habit_name: habit.name,
        logged_value: log.value,
        target_value: habit.target_value,
        unit: habit.unit_abbreviation ?? undefined,
      };
      const day = new Date(`${log.date}T00:00:00`).toLocaleDateString("en-GB", {
        day: "numeric",
        month: "short",
      });
      return [
        composerItem("HABIT_LOG", log.id, snapshot, shared(habit.publishing_type), {
          detail: `${amount(snapshot)} · ${day}`,
        }),
      ];
    }),
    ...[...library.tasks].sort((a, b) => Number(b.completed ?? false) - Number(a.completed ?? false)).map((task) =>
      composerItem(
        "TASK",
        task.id,
        { task_id: task.id, title: task.title, completed: Boolean(task.completed) },
        shared(task.publishing_type),
        { detail: task.completed ? "Done" : "" },
      ),
    ),
    ...library.learnings.map((learning) =>
      composerItem(
        "LEARNING",
        learning.id,
        { title: learning.title, takeaway: learning.takeaway ?? undefined, category: learning.category ?? undefined },
        learning.publishing_type,
      ),
    ),
    ...library.goals.map((goal) =>
      composerItem(
        "GOAL",
        goal.id,
        { goal_id: goal.id, title: goal.title },
        shared(goal.publishing_type),
      ),
    ),
  ];
}

import { beforeEach, describe, expect, it, vi } from "vitest";
import { PublishingType } from "@/shared/types/publishing_types";
import type { UserHabitProgress } from "../types/habits";

const getMine = vi.hoisted(() => vi.fn());
const remove = vi.hoisted(() => vi.fn());

vi.mock("@/core/api/prefetch", () => ({ getWithPrefetch: getMine }));
vi.mock("@/core/api/client", async (original) => ({
  ...(await original<typeof import("@/core/api/client")>()),
  default: { delete: remove },
}));
vi.mock("../services/habitsApi", () => ({ takeHabitTemplate: vi.fn() }));
vi.mock("../services/habitLogsApi", () => ({ postHabitLog: vi.fn() }));

import { postHabitLog } from "../services/habitLogsApi";
import { takeHabitTemplate } from "../services/habitsApi";
import { useUserHabitDataStore } from "./userHabitProgressStore";

const habit = (id: string, extra: Partial<UserHabitProgress> = {}): UserHabitProgress => ({
  template_id: id,
  name: id,
  value: 2,
  streak: 1,
  target_value: 5,
  unit_name: null,
  unit_abbreviation: "km",
  min_value: 0,
  target_type: "DAILY",
  publishing_type: PublishingType.PUBLIC,
  ...extra,
});
const target = {
  target_value: 9,
  target_type: "WEEKLY",
  publishing_type: PublishingType.FRIENDS,
} as const;
const store = () => useUserHabitDataStore.getState();
const ids = () => store().user_habits.map((h) => h.template_id);
const down = () => Promise.reject(new Error("down"));

beforeEach(() => {
  vi.clearAllMocks();
  getMine.mockResolvedValue({ data: [] });
  useUserHabitDataStore.setState({
    user_habits: [habit("a"), habit("b"), habit("c")],
    loaded: true,
  });
});

describe("habit changes show at once and go back on failure", () => {
  it("adding", async () => {
    vi.mocked(takeHabitTemplate).mockImplementation(down);
    const saving = store().saveHabit(
      { template_id: "new", ...target },
      { name: "New", unit_abbreviation: null },
    );
    expect(store().user_habits[3]).toMatchObject({ name: "New", target_value: 9, value: 0 });
    await expect(saving).rejects.toThrow("down");
    expect(ids()).toEqual(["a", "b", "c"]);
  });

  it("editing", async () => {
    vi.mocked(takeHabitTemplate).mockImplementation(down);
    const saving = store().saveHabit({ template_id: "b", ...target }, habit("b"));
    expect(store().user_habits[1]).toMatchObject({ ...target, value: 2 });
    await expect(saving).rejects.toThrow("down");
    expect(store().user_habits[1]).toEqual(habit("b"));
  });

  it("removing", async () => {
    remove.mockImplementation(down);
    const removing = store().removeHabit("b");
    expect(ids()).toEqual(["a", "c"]);
    await expect(removing).rejects.toThrow("down");
    expect(ids()).toEqual(["a", "b", "c"]);
  });

  it("logging keeps newer server values", async () => {
    let fail: (error: Error) => void = () => {};
    vi.mocked(postHabitLog).mockReturnValue(new Promise((_, reject) => (fail = reject)));
    const logging = store().logHabit({
      template_id: "b",
      value: 3,
      date: "2027-01-02",
      mode: "INCREMENT",
    });
    expect(store().user_habits[1].value).toBe(5);
    getMine.mockResolvedValue({ data: [habit("b", { value: 4 })] });
    await store().fetchUserHabit();
    fail(new Error("down"));
    await expect(logging).rejects.toThrow("down");
    expect(store().user_habits[0].value).toBe(4);
  });
});

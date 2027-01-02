import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import type { UserHabitProgress } from "@/features/habits/types/habits";

const postHabitLog = vi.fn();

vi.mock("@/features/habits/services/habitLogsApi", () => ({
  postHabitLog: (...args: unknown[]) => postHabitLog(...args),
  listHabitLogs: vi.fn().mockResolvedValue([]),
  deleteHabitLog: vi.fn(),
}));
vi.mock("@/features/gamification/store/rewardStore", () => ({
  announceRewardsAndSyncXp: vi.fn(),
}));

import { useToastStore } from "@/shared/store/toastStore";
import { useUserHabitDataStore } from "@/features/habits/store/userHabitProgressStore";
import HabitLogModal from "./HabitLogModal";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

const habit: UserHabitProgress = {
  template_id: "t1",
  name: "Running",
  value: 2,
  streak: 0,
  target_value: 5,
  unit_name: "Kilometers",
  unit_abbreviation: "km",
  min_value: 0,
  target_type: "DAILY",
  publishing_type: null,
};

let container: HTMLDivElement;
let root: Root;
const fetchUserHabit = vi.fn().mockResolvedValue(undefined);
const onClose = vi.fn();

beforeEach(() => {
  window.matchMedia = vi.fn().mockReturnValue({ matches: false }) as never;
  container = document.createElement("div");
  document.body.appendChild(container);
  root = createRoot(container);
  useUserHabitDataStore.setState({ fetchUserHabit, user_habits: [habit] });
  useToastStore.setState({ toasts: [] });
  postHabitLog.mockReset().mockResolvedValue({ rewards: null });
  fetchUserHabit.mockClear();
  onClose.mockClear();
});

afterEach(() => {
  act(() => root.unmount());
  container.remove();
});

async function submit(h: UserHabitProgress) {
  await act(async () => root.render(<HabitLogModal habit={h} onClose={onClose} />));
  await act(async () => {
    document
      .querySelector("form")
      ?.dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
  });
}

const progress = () => useUserHabitDataStore.getState().user_habits[0].value;
const type = (text: string) =>
  act(async () => {
    const input = document.querySelector<HTMLInputElement>('input[type="number"]')!;
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value")!.set!.call(input, text);
    input.dispatchEvent(new Event("input", { bubbles: true }));
  });

describe("HabitLogModal", () => {
  it("sets today's value for a daily habit and refreshes", async () => {
    await submit(habit);
    expect(postHabitLog).toHaveBeenCalledWith(
      expect.objectContaining({ template_id: "t1", value: 2, mode: "SET" }),
    );
    expect(fetchUserHabit).toHaveBeenCalledOnce();
    expect(onClose).toHaveBeenCalledOnce();
  });

  it("asks for a number when a weekly habit is left blank", async () => {
    await submit({ ...habit, target_type: "WEEKLY" });
    expect(postHabitLog).not.toHaveBeenCalled();
    expect(document.body.textContent).toContain("Please enter a valid number.");
  });

  it("fills progress and closes before the server answers", async () => {
    postHabitLog.mockReturnValue(new Promise(() => {}));
    const weekly: UserHabitProgress = { ...habit, target_type: "WEEKLY" };
    await act(async () => root.render(<HabitLogModal habit={weekly} onClose={onClose} />));
    await type("3");
    await submit(weekly);
    expect(onClose).toHaveBeenCalledOnce();
    expect(progress()).toBe(5);
  });

  it("puts progress back when saving fails and can try again", async () => {
    postHabitLog.mockRejectedValueOnce(new Error("nope"));
    await act(async () => root.render(<HabitLogModal habit={habit} onClose={onClose} />));
    await type("5");
    await submit(habit);
    expect(progress()).toBe(2);
    const [toast] = useToastStore.getState().toasts;
    expect(toast.action?.label).toBe("Try again");

    await act(async () => toast.action?.onClick());
    expect(progress()).toBe(5);
    const [first, second] = postHabitLog.mock.calls.map(([payload]) => payload);
    expect(second).toEqual(first);
    expect(first.client_request_id).toBeTruthy();
  });

  it("does not accept a daily value below zero", async () => {
    await act(async () => root.render(<HabitLogModal habit={habit} onClose={onClose} />));
    await type("-1");
    await submit(habit);
    expect(postHabitLog).not.toHaveBeenCalled();
  });
});

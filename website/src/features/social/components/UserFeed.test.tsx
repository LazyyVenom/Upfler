import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const fetchSuggestedHabits = vi.fn();

vi.mock("@/features/habits/services/habitsApi", () => ({
  fetchSuggestedHabits: (...args: unknown[]) => fetchSuggestedHabits(...args),
}));
vi.mock("./FeedPostCard", () => ({
  FeedPostCard: ({ post }: { post: { id: string } }) => <article>{post.id}</article>,
}));

import { useUserHabitDataStore } from "@/features/habits/store/userHabitProgressStore";
import { useSocialFeedStore } from "../store/socialFeedStore";
import UserFeed from "./UserFeed";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

let container: HTMLDivElement;
let root: Root;

beforeEach(() => {
  container = document.createElement("div");
  document.body.appendChild(container);
  root = createRoot(container);
  fetchSuggestedHabits.mockReset().mockResolvedValue([
    { id: "t1", name: "Morning Run", category_name: "Health", reason: "You like Health" },
    { id: "t2", name: "Journal", category_name: "Mind", reason: null },
  ]);
});

afterEach(() => {
  act(() => root.unmount());
  container.remove();
});

async function render(filter: string, habits: object[]) {
  useUserHabitDataStore.setState({ loaded: true, error: null, user_habits: habits as never });
  useSocialFeedStore.setState({
    filter: filter as never,
    posts: ["p1", "p2", "p3", "p4"].map((id) => ({ id })) as never,
    total: 4,
    loading: false,
    error: null,
    ensureFeed: vi.fn(),
  });
  await act(async () => {
    root.render(
      <MemoryRouter>
        <UserFeed />
      </MemoryRouter>,
    );
    await new Promise((resolve) => setTimeout(resolve, 0));
  });
  return container.textContent ?? "";
}

describe("Habit suggestions in the feed", () => {
  it("sit after the third post with the reason or the category", async () => {
    const text = await render("all", [{ template_id: "mine" }]);
    expect(text.indexOf("Try something new")).toBeGreaterThan(text.indexOf("p3"));
    expect(text.indexOf("Try something new")).toBeLessThan(text.indexOf("p4"));
    expect(text).toContain("You like Health");
    expect(text).toContain("Mind");
  });

  it("stay out of your own posts", async () => {
    expect(await render("my_logs", [{ template_id: "mine" }])).not.toContain("Try something new");
  });

  it("leave people without habits to the first habit card", async () => {
    expect(await render("all", [])).not.toContain("Try something new");
    expect(fetchSuggestedHabits).not.toHaveBeenCalled();
  });
});

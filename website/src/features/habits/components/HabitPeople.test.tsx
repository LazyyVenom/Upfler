import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, expect, it, vi } from "vitest";

const fetchHabitPeople = vi.hoisted(() => vi.fn());
vi.mock("../services/habitsApi", () => ({ fetchHabitPeople }));

import { HabitPeople } from "./HabitPeople";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

let root: Root;
let container: HTMLDivElement;

const render = (count: number) =>
  act(async () =>
    root.render(
      <MemoryRouter>
        <HabitPeople templateId="h1" count={count} />
      </MemoryRouter>,
    ),
  );

beforeEach(() => {
  container = document.body.appendChild(document.createElement("div"));
  root = createRoot(container);
});

afterEach(() => {
  act(() => root.unmount());
  container.remove();
});

it("stays hidden when nobody else does the habit", async () => {
  await render(0);
  expect(container.textContent).toBe("");
});

it("opens the people who do the habit", async () => {
  fetchHabitPeople.mockResolvedValue({
    items: [{ username: "maya", name: "Maya", avatar_url: null, you_follow: false, follows_you: false }],
    page: 1,
    pages: 1,
    total: 1,
    size: 20,
  });
  await render(1);
  const button = container.querySelector("button");
  expect(button?.textContent).toBe("1 person does this");
  await act(async () => button?.click());
  expect(fetchHabitPeople).toHaveBeenCalledWith("h1", 1);
  const dialog = document.querySelector('[role="dialog"]');
  expect(dialog?.textContent).toContain("@maya");
  expect(dialog?.textContent).toContain("Follow");
});

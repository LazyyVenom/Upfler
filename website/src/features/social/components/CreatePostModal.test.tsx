import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { PublishingType } from "@/shared/types/publishing_types";
import type { PostSuggestion } from "../types/feed";

vi.mock("../services/socialApi", async (original) => ({
  ...(await original<typeof import("../services/socialApi")>()),
  fetchPostSuggestions: vi.fn(),
}));

import { fetchPostSuggestions } from "../services/socialApi";
import { useSocialFeedStore } from "../store/socialFeedStore";
import { CreatePostModal } from "./CreatePostModal";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

const log = (id: string, name: string, extra: Partial<PostSuggestion> = {}): PostSuggestion => ({
  id,
  attachment_type: "HABIT_LOG",
  publishing_type: PublishingType.PUBLIC,
  already_posted: false,
  snapshot_data: { habit_name: name, logged_value: 5, target_value: 5, unit: "km" },
  ...extra,
});

const addPost = vi.fn();
const onClose = vi.fn();
let container: HTMLDivElement;
let root: Root;

beforeEach(() => {
  vi.clearAllMocks();
  addPost.mockResolvedValue(undefined);
  useSocialFeedStore.setState({ addPost });
  container = document.createElement("div");
  document.body.appendChild(container);
  root = createRoot(container);
});

afterEach(() => {
  act(() => root.unmount());
  container.remove();
});

const open = async (suggestions: PostSuggestion[]) => {
  vi.mocked(fetchPostSuggestions).mockResolvedValue(suggestions);
  await act(async () =>
    root.render(
      <MemoryRouter>
        <CreatePostModal onClose={onClose} />
      </MemoryRouter>,
    ),
  );
};
const button = (text: string) =>
  [...document.body.querySelectorAll("button")].find((b) => b.textContent?.trim() === text)!;
const chip = (name: string) =>
  [...document.body.querySelectorAll<HTMLButtonElement>('[role="checkbox"]')].find((b) =>
    b.textContent?.includes(name),
  )!;
const click = (element: HTMLElement) => act(async () => element.click());

describe("CreatePostModal", () => {
  it("posts today's logs in one tap", async () => {
    await open([log("l1", "Run"), log("l2", "Read", { already_posted: true })]);
    expect(chip("Run").getAttribute("aria-checked")).toBe("true");
    expect(chip("Read").getAttribute("aria-checked")).toBe("false");

    await click(button("Post"));
    expect(addPost).toHaveBeenCalledWith(
      expect.objectContaining({ publishingType: PublishingType.PUBLIC, todayCount: 1 }),
    );
    expect(addPost.mock.calls[0][0].attachments).toEqual([
      expect.objectContaining({ attachment_type: "HABIT_LOG", habit_log_id: "l1" }),
    ]);
    expect(onClose).toHaveBeenCalled();
  });

  it("shows only the title until details are opened", async () => {
    await open([]);
    expect(document.body.querySelector("textarea")).toBeNull();
    expect((button("Post") as HTMLButtonElement).disabled).toBe(true);
    await click(button("Add details"));
    expect(document.body.querySelector("textarea")).not.toBeNull();
  });

  it("offers public and friends only", async () => {
    await open([]);
    const tabs = [...document.body.querySelectorAll('[role="tab"]')].map((t) => t.textContent);
    expect(tabs).toEqual(["Public", "Friends"]);
  });

  it("never picks a habit that is less public than the post", async () => {
    await open([log("l1", "Journal", { publishing_type: PublishingType.FRIENDS })]);
    expect(chip("Journal").getAttribute("aria-checked")).toBe("false");

    await click(button("Friends"));
    expect(chip("Journal").getAttribute("aria-checked")).toBe("true");

    await click(chip("Journal"));
    await click(chip("Journal"));
    await click(button("Public"));
    expect(chip("Journal").getAttribute("aria-checked")).toBe("false");
  });

  it("keeps the post open when it fails", async () => {
    addPost.mockRejectedValue(new Error("nope"));
    await open([log("l1", "Run")]);
    await click(button("Post"));
    expect(document.body.querySelector('[role="alert"]')).not.toBeNull();
    expect(onClose).not.toHaveBeenCalled();
  });
});

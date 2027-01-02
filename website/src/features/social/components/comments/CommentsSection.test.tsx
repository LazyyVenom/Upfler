import { act } from "react";
import { createRoot, type Root } from "react-dom/client";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../../services/commentsApi", () => ({
  COMMENTS_PAGE_SIZE: 20,
  createComment: vi.fn(),
  deleteComment: vi.fn(),
  setCommentLike: vi.fn(),
  listComments: vi.fn().mockResolvedValue({ items: [], total: 0 }),
}));

import { useAuthStore } from "@/features/auth/store/authStore";
import { useUserDataStore } from "@/features/profile/store/userDataStore";
import { createComment, deleteComment, listComments, setCommentLike } from "../../services/commentsApi";
import type { PostComment } from "../../types/comment";
import { CommentsSection } from "./CommentsSection";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

let container: HTMLDivElement;
let root: Root;

beforeEach(() => {
  Element.prototype.scrollIntoView = vi.fn();
  useAuthStore.setState({ accessToken: "token" });
  container = document.createElement("div");
  document.body.appendChild(container);
  root = createRoot(container);
});

afterEach(() => {
  act(() => root.unmount());
  container.remove();
  useAuthStore.setState({ accessToken: null });
});

const comment = (id: string, parent_id: string | null = null): PostComment => ({
  id,
  post_id: "1",
  parent_id,
  content: `text ${id}`,
  mentions: [],
  created_at: "2027-01-01T10:00:00Z",
  author: { username: "asha", name: "Asha", avatar_url: null, level: 1, tier_name: "Scout" },
  can_delete: true,
  likes_count: 0,
  liked: false,
});

const button = (text: string) =>
  [...document.body.querySelectorAll("button")].find((b) => b.textContent?.trim() === text);
const click = (element: HTMLElement | undefined) => act(async () => element!.click());

const render = (state?: unknown, hash = "#comments") =>
  act(async () => {
    root.render(
      <MemoryRouter initialEntries={[{ pathname: "/p/1", hash, state }]}>
        <CommentsSection postId="1" />
      </MemoryRouter>,
    );
  });

describe("CommentsSection", () => {
  it("starts in the comment box when opened to write a comment", async () => {
    await render({ compose: true });
    expect(document.activeElement?.id).toBe("comment-input");
  });

  it("does not take focus when only viewing comments", async () => {
    await render();
    expect(document.activeElement).toBe(document.body);
  });

  describe("likes", () => {
    const heart = () =>
      container.querySelector<HTMLButtonElement>('button[aria-label="Like Asha\'s comment"]')!;
    beforeEach(() => {
      useUserDataStore.setState({ username: "demo" });
      vi.mocked(listComments).mockResolvedValueOnce({ items: [comment("a")], total: 1 });
    });
    afterEach(() => useUserDataStore.setState({ username: "" }));

    it("fill the heart and take the count from the server", async () => {
      vi.mocked(setCommentLike).mockResolvedValueOnce({ liked: true, likes_count: 3 });
      await render();
      await click(heart());
      expect(setCommentLike).toHaveBeenCalledWith("a", true);
      expect(heart().getAttribute("aria-pressed")).toBe("true");
      expect(heart().textContent).toBe("3");
    });

    it("go back when saving fails", async () => {
      vi.mocked(setCommentLike).mockRejectedValueOnce(new Error("down"));
      await render();
      await click(heart());
      expect(heart().getAttribute("aria-pressed")).toBe("false");
      expect(heart().textContent).toBe("");
    });
  });

  describe("sending", () => {
    const input = () => document.querySelector<HTMLTextAreaElement>("#comment-input")!;
    const send = async (text: string) => {
      await act(async () => {
        Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, "value")!.set!.call(
          input(),
          text,
        );
        input().dispatchEvent(new Event("input", { bubbles: true }));
      });
      await click(document.querySelector<HTMLElement>('[aria-label="Post comment"]')!);
    };
    const heading = () => container.querySelector("h2")?.textContent;

    beforeEach(() => {
      useUserDataStore.setState({ username: "demo", first_name: "Demo" });
      vi.mocked(listComments).mockResolvedValueOnce({ items: [comment("a")], total: 1 });
    });
    afterEach(() => useUserDataStore.setState({ username: "", first_name: "" }));

    it("shows the comment before the server answers, then the saved one", async () => {
      let finish: (saved: PostComment) => void = () => {};
      vi.mocked(createComment).mockReturnValueOnce(new Promise((resolve) => (finish = resolve)));
      await render();
      await send("nice work");
      expect(container.querySelector('li[aria-busy="true"]')?.textContent).toContain("nice work");
      expect(input().value).toBe("");
      expect(heading()).toBe("Comments2");

      await act(async () => finish(comment("saved")));
      expect(container.querySelector('li[aria-busy="true"]')).toBeNull();
      expect(container.querySelector("#comment-saved")).not.toBeNull();
      expect(heading()).toBe("Comments2");
    });

    it("gives the text back when it fails", async () => {
      vi.mocked(createComment).mockRejectedValueOnce(new Error("down"));
      await render();
      await send("nice work");
      expect(container.querySelectorAll("li")).toHaveLength(1);
      expect(input().value).toBe("nice work");
      expect(heading()).toBe("Comments1");
    });
  });

  describe("replies", () => {
    beforeEach(() => {
      useUserDataStore.setState({ username: "demo" });
      vi.mocked(listComments).mockResolvedValue({
        items: [comment("a"), comment("b"), comment("a1", "a"), comment("a2", "a")],
        total: 4,
      });
    });
    afterEach(() => {
      useUserDataStore.setState({ username: "" });
      vi.mocked(listComments).mockResolvedValue({ items: [], total: 0 });
    });

    it("stay folded until opened", async () => {
      await render();
      expect(container.textContent).not.toContain("text a1");
      await click(button("View 2 replies"));
      expect(container.textContent).toContain("text a1");
      await click(button("Hide replies"));
      expect(container.textContent).not.toContain("text a1");
    });

    it("open when a notification links to one", async () => {
      await render(undefined, "#comment-a2");
      expect(container.textContent).toContain("text a2");
    });

    it("send to the chosen comment and show right away", async () => {
      vi.mocked(createComment).mockResolvedValue(comment("b1", "b"));
      await render();
      await click(document.querySelector<HTMLElement>("#comment-b button[aria-label^=Reply]")!);
      const input = document.activeElement as HTMLTextAreaElement;
      expect(input.id).toBe("comment-input");
      expect(container.textContent).toContain("Replying to Asha");

      await act(async () => {
        Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, "value")!.set!.call(
          input,
          "me too",
        );
        input.dispatchEvent(new Event("input", { bubbles: true }));
      });
      await click(document.querySelector<HTMLElement>('[aria-label="Post comment"]')!);
      expect(createComment).toHaveBeenCalledWith("1", "me too", "b");
      expect(container.textContent).toContain("text b1");
      expect(container.textContent).not.toContain("Replying to");
    });

    it("are removed with their comment", async () => {
      vi.mocked(deleteComment).mockResolvedValue(undefined);
      await render();
      await click(
        document.querySelector<HTMLElement>('#comment-a button[aria-haspopup="menu"]')!,
      );
      await click(button("Delete comment"));
      expect(document.body.textContent).toContain("Its replies will be deleted too.");
      await click(button("Delete"));
      expect(container.querySelector("h2")?.textContent).toBe("Comments1");
    });

    it("come back with their comment when deleting fails", async () => {
      vi.mocked(deleteComment).mockRejectedValueOnce(new Error("down"));
      await render();
      const order = () => [...container.querySelectorAll("ul > li")].map((li) => li.id);
      const before = order();
      await click(
        document.querySelector<HTMLElement>('#comment-a button[aria-haspopup="menu"]')!,
      );
      await click(button("Delete comment"));
      await click(button("Delete"));
      expect(order()).toEqual(before);
      expect(container.querySelector("h2")?.textContent).toBe("Comments4");
    });
  });
});

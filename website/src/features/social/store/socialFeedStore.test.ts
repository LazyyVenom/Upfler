import { beforeEach, describe, expect, it, vi } from "vitest";
import { PublishingType } from "@/shared/types/publishing_types";
import { draftPost } from "../utils/drafts";

vi.mock("../services/socialApi", () => ({
  createPostApi: vi.fn(),
  deletePostApi: vi.fn(),
  fetchFeedApi: vi.fn(),
  fetchPostApi: vi.fn(),
  fetchUserPostsApi: vi.fn(),
  toggleReactionApi: vi.fn(),
}));

import { createPostApi, deletePostApi } from "../services/socialApi";
import { useSocialFeedStore } from "./socialFeedStore";

const data = { title: "Ran 5 km", content: "", publishingType: PublishingType.PUBLIC } as const;
const post = (id: string) => draftPost(id, data);
const store = () => useSocialFeedStore.getState();
const ids = (posts: { id: string }[]) => posts.map((p) => p.id);

beforeEach(() => {
  store().clearFeed();
  vi.clearAllMocks();
  useSocialFeedStore.setState({
    posts: [post("a"), post("b"), post("c")],
    total: 3,
    userPosts: [post("b")],
    userPostsTotal: 1,
  });
});

describe("posting", () => {
  it("shows the post at once and swaps in the saved one", async () => {
    vi.mocked(createPostApi).mockResolvedValue(post("saved"));
    const sending = store().addPost(data);
    expect(store().outbox[0].post.title).toBe("Ran 5 km");
    await sending;
    expect(store().outbox).toEqual([]);
    expect(ids(store().posts)).toEqual(["saved", "a", "b", "c"]);
    expect(store().total).toBe(4);
  });

  it("keeps a failed post to try again", async () => {
    vi.mocked(createPostApi).mockRejectedValueOnce(new Error("down"));
    await store().addPost(data);
    expect(store().outbox[0].failed).toBe(true);
    expect(store().posts).toHaveLength(3);

    vi.mocked(createPostApi).mockResolvedValue(post("saved"));
    await store().retryPost(store().outbox[0].post.id);
    expect(store().outbox).toEqual([]);
    expect(store().posts[0].id).toBe("saved");
  });

  it("drops a post that lands after signing out", async () => {
    vi.mocked(createPostApi).mockResolvedValue(post("saved"));
    const sending = store().addPost(data);
    store().clearFeed();
    await sending;
    expect(store().posts).toEqual([]);
  });
});

describe("deleting", () => {
  it("removes the post everywhere before the server answers", () => {
    vi.mocked(deletePostApi).mockReturnValue(new Promise(() => {}));
    void store().deletePost("b");
    expect(ids(store().posts)).toEqual(["a", "c"]);
    expect(store().userPosts).toEqual([]);
    expect([store().total, store().userPostsTotal]).toEqual([2, 0]);
  });

  it("puts the post back in place when it fails", async () => {
    vi.mocked(deletePostApi).mockRejectedValue(new Error("down"));
    await store().deletePost("b");
    expect(ids(store().posts)).toEqual(["a", "b", "c"]);
    expect(ids(store().userPosts)).toEqual(["b"]);
    expect([store().total, store().userPostsTotal]).toEqual([3, 1]);
  });
});

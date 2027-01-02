import { afterEach, beforeEach, expect, it, vi } from "vitest";

vi.mock("@/lib/analytics", () => ({ reportError: vi.fn(), track: vi.fn(), resetAnalytics: vi.fn() }));

const fetchMock = vi.fn();
const FEED = { url: "/social/feed", params: { filter: "all", page: 1 } };

async function setup(status = 200) {
  vi.resetModules();
  const { startEarlyRequests } = await import("@/core/api/earlyRequests");
  const { getWithPrefetch, prefetch } = await import("@/core/api/prefetch");
  fetchMock.mockImplementation(async () => new Response(JSON.stringify({ from: "early" }), { status }));
  startEarlyRequests("https://api.test", "t1", [FEED]);
  fetchMock.mockImplementation(async () => new Response(JSON.stringify({ from: "app" }), { status: 200 }));
  return { getWithPrefetch, prefetch };
}

beforeEach(() => {
  delete window.__upflerEarly;
  localStorage.clear();
  localStorage.setItem("access_token", "t1");
  fetchMock.mockReset();
  vi.stubGlobal("fetch", fetchMock);
});

afterEach(() => vi.unstubAllGlobals());

it("uses the early response once", async () => {
  const { getWithPrefetch, prefetch } = await setup();
  expect(fetchMock.mock.calls[0][0]).toBe("https://api.test/social/feed?filter=all&page=1");
  prefetch(FEED.url, FEED.params);
  const first = await getWithPrefetch(FEED.url, { params: FEED.params });
  expect(first.data).toEqual({ from: "early" });
  expect(fetchMock).toHaveBeenCalledTimes(1);
  const second = await getWithPrefetch(FEED.url, { params: FEED.params });
  expect(second.data).toEqual({ from: "app" });
});

it("asks again when the early request failed", async () => {
  const { getWithPrefetch, prefetch } = await setup(401);
  prefetch(FEED.url, FEED.params);
  expect((await getWithPrefetch(FEED.url, { params: FEED.params })).data).toEqual({ from: "app" });
});

it("never hands one account's data to another", async () => {
  const { getWithPrefetch, prefetch } = await setup();
  prefetch(FEED.url, FEED.params);
  localStorage.setItem("access_token", "t2");
  expect((await getWithPrefetch(FEED.url, { params: FEED.params })).data).toEqual({ from: "app" });
});

it("does not start once the app has taken over", async () => {
  const { prefetch } = await setup();
  prefetch("/xp/me");
  const { startEarlyRequests } = await import("@/core/api/earlyRequests");
  const before = fetchMock.mock.calls.length;
  startEarlyRequests("https://api.test", "t1", [FEED]);
  expect(fetchMock).toHaveBeenCalledTimes(before);
});

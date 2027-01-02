import { act } from "react";
import { createRoot } from "react-dom/client";
import { expect, it, vi } from "vitest";

vi.mock("./FeedPostMarkdown", () => new Promise(() => {}));

import { PostBody } from "./PostBody";

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;

it("shows separate paragraphs while the formatter loads", async () => {
  const container = document.createElement("div");
  const root = createRoot(container);
  await act(async () => root.render(<PostBody content={"One\ntwo\n\nThree\n"} mentions={[]} />));
  expect([...container.querySelectorAll("p")].map((p) => p.textContent)).toEqual(["One\ntwo", "Three"]);
  act(() => root.unmount());
});

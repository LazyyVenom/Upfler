import { describe, expect, it } from "vitest";
import { continueList, removeListMarker } from "./listEditing";

const at = (marked: string): [string, number] => [marked.replace("|", ""), marked.indexOf("|")];
const show = (edit: { text: string; caret: number } | null) =>
  edit && `${edit.text.slice(0, edit.caret)}|${edit.text.slice(edit.caret)}`;

describe("continueList", () => {
  it.each([
    ["- one|", "- one\n- |"],
    ["- one| two", "- one\n- | two"],
    ["hi\n  * one|\nbye", "hi\n  * one\n  * |\nbye"],
    ["9. nine|", "9. nine\n10. |"],
    ["- [x] done|", "- [x] done\n- [ ] |"],
    ["- one\n- |", "- one\n|"],
    ["- one\n- |\nbye", "- one\n|\nbye"],
  ])("%j becomes %j", (before, after) => {
    expect(show(continueList(...at(before)))).toBe(after);
  });

  it.each(["|", "plain|", "-dash|", "\n|", "|- one", "- one\n|"])("leaves %j alone", (before) => {
    expect(continueList(...at(before))).toBeNull();
  });
});

describe("removeListMarker", () => {
  it.each([
    ["- one\n- |", "- one\n|"],
    ["- [ ] |", "|"],
    ["1. |one", "|one"],
  ])("%j becomes %j", (before, after) => {
    expect(show(removeListMarker(...at(before)))).toBe(after);
  });

  it.each(["- one|", "plain|", "|"])("leaves %j alone", (before) => {
    expect(removeListMarker(...at(before))).toBeNull();
  });
});

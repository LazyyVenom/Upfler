export interface TextEdit {
  text: string;
  caret: number;
}

const LIST_ITEM = /^([ \t]*)([-*+]|\d{1,9}[.)])( +)(\[[ xX]\] +)?/;

function itemAt(text: string, caret: number) {
  const start = caret === 0 ? 0 : text.lastIndexOf("\n", caret - 1) + 1;
  const nextBreak = text.indexOf("\n", caret);
  const end = nextBreak === -1 ? text.length : nextBreak;
  const match = LIST_ITEM.exec(text.slice(start, end));
  if (!match || caret < start + match[0].length) return null;
  const [marker, indent, bullet, gap, checkbox] = match;
  return { start, end, marker, indent, bullet, gap, checkbox };
}

function nextBullet(bullet: string): string {
  const number = Number.parseInt(bullet, 10);
  return Number.isNaN(number) ? bullet : `${number + 1}${bullet.slice(-1)}`;
}

export function continueList(text: string, caret: number): TextEdit | null {
  const item = itemAt(text, caret);
  if (!item) return null;
  const { start, end, marker, indent, bullet, gap, checkbox } = item;
  if (!text.slice(start + marker.length, end).trim()) {
    return { text: text.slice(0, start) + text.slice(end), caret: start };
  }
  const inserted = `\n${indent}${nextBullet(bullet)}${gap}${checkbox ? "[ ] " : ""}`;
  return {
    text: text.slice(0, caret) + inserted + text.slice(caret),
    caret: caret + inserted.length,
  };
}

export function removeListMarker(text: string, caret: number): TextEdit | null {
  const item = itemAt(text, caret);
  if (!item || caret !== item.start + item.marker.length) return null;
  return { text: text.slice(0, item.start) + text.slice(caret), caret: item.start };
}

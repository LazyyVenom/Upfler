import { Suspense, useId, useState, type ReactNode } from "react";
import { FaBold, FaCheckSquare, FaCode, FaItalic, FaListUl, FaQuoteRight } from "react-icons/fa";
import { track } from "@/lib/analytics";
import { MentionTextarea } from "@/shared/components/MentionTextarea";
import { lazyPage } from "@/shared/utils/lazyPage";

const PostPreviewMarkdown = lazyPage(() => import("./PostPreviewMarkdown"));

const TOOLS: { label: string; icon: ReactNode; prefix: string; suffix?: string }[] = [
  { label: "Bold", icon: <FaBold size={11} />, prefix: "**", suffix: "**" },
  { label: "Italic", icon: <FaItalic size={11} />, prefix: "*", suffix: "*" },
  { label: "Code", icon: <FaCode size={11} />, prefix: "`", suffix: "`" },
  { label: "Quote", icon: <FaQuoteRight size={10} />, prefix: "> " },
  { label: "List", icon: <FaListUl size={11} />, prefix: "- " },
  { label: "Checklist", icon: <FaCheckSquare size={11} />, prefix: "- [ ] " },
];

interface PostDetailsProps {
  value: string;
  onChange: (value: string) => void;
}

export default function PostDetails({ value, onChange }: PostDetailsProps) {
  const inputId = useId();
  const [preview, setPreview] = useState(false);

  const insert = (prefix: string, suffix = "") => {
    const field = document.getElementById(inputId) as HTMLTextAreaElement | null;
    if (!field) return;
    const { selectionStart: start, selectionEnd: end } = field;
    const selected = value.slice(start, end);
    onChange(value.slice(0, start) + prefix + selected + suffix + value.slice(end));
    requestAnimationFrame(() => {
      field.focus();
      field.setSelectionRange(start + prefix.length, start + prefix.length + selected.length);
    });
  };

  return (
    <div className="rounded-xl border border-ui-border bg-ui-surface-raised overflow-hidden focus-within:border-ui-accent transition-colors">
      {preview ? (
        <div className="min-h-28 max-h-64 overflow-y-auto p-3.5 post-markdown text-sm text-ui-text">
          <Suspense fallback={<p className="whitespace-pre-wrap break-words">{value}</p>}>
            <PostPreviewMarkdown content={value} />
          </Suspense>
        </div>
      ) : (
        <MentionTextarea
          id={inputId}
          autoFocus
          rows={4}
          maxLength={10_000}
          placeholder="Tell people more"
          aria-label="Details"
          value={value}
          onChange={onChange}
          onMentionInserted={() => track("mention_inserted", { surface: "post" })}
          className="block w-full p-3.5 text-sm bg-transparent border-0 text-ui-text focus:outline-hidden resize-none leading-relaxed"
        />
      )}
      <div className="flex items-center gap-1 px-2 py-1 text-ui-text-muted">
        {!preview &&
          TOOLS.map((tool) => (
            <button
              key={tool.label}
              type="button"
              title={tool.label}
              aria-label={tool.label}
              onMouseDown={(event) => event.preventDefault()}
              onClick={() => insert(tool.prefix, tool.suffix)}
              className="p-2 rounded-md hover:bg-ui-hover hover:text-ui-text transition-colors cursor-pointer"
            >
              {tool.icon}
            </button>
          ))}
        {value.trim() && (
          <button
            type="button"
            onClick={() => setPreview(!preview)}
            className="ml-auto px-2 py-1.5 rounded-md text-xs font-semibold hover:bg-ui-hover hover:text-ui-text transition-colors cursor-pointer"
          >
            {preview ? "Edit" : "Preview"}
          </button>
        )}
      </div>
    </div>
  );
}

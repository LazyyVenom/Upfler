import { Suspense } from "react";
import { lazyPage } from "@/shared/utils/lazyPage";

const FeedPostMarkdown = lazyPage(() => import("./FeedPostMarkdown"));

interface PostBodyProps {
  content: string;
  mentions: string[];
}

export function PostBody({ content, mentions }: PostBodyProps) {
  const paragraphs = content.trim().split(/\n\s*\n/);
  return (
    <div className="post-markdown text-[15px] lg:text-sm text-ui-text text-left">
      <Suspense
        fallback={paragraphs.map((text, index) => (
          <p key={index} className="whitespace-pre-wrap break-words">
            {text}
          </p>
        ))}
      >
        <FeedPostMarkdown content={content} mentions={mentions} />
      </Suspense>
    </div>
  );
}

import { FaChevronDown } from "react-icons/fa";
import { countLabel } from "@/shared/utils/plural";
import type { PostComment } from "../../types/comment";
import { CommentRow } from "./CommentRow";

interface CommentThreadProps {
  comment: PostComment;
  replies: PostComment[];
  open: boolean;
  myUsername: string | undefined;
  isLoggedIn: boolean;
  onToggle: () => void;
  onDelete: (comment: PostComment) => Promise<boolean>;
  onReply: (comment: PostComment) => void;
  onLike: (comment: PostComment) => void;
}

export function CommentThread({
  comment,
  replies,
  open,
  myUsername,
  isLoggedIn,
  onToggle,
  onDelete,
  onReply,
  onLike,
}: CommentThreadProps) {
  const row = (item: PostComment) => ({
    comment: item,
    isLoggedIn,
    isOwn: Boolean(myUsername) && item.author.username.toLowerCase() === myUsername,
    onDelete,
    onReply,
    onLike,
  });

  return (
    <CommentRow
      {...row(comment)}
      hasReplies={replies.length > 0}
      threadToggle={
        replies.length > 0 && (
          <button
            type="button"
            aria-expanded={open}
            onClick={onToggle}
            className="flex items-center gap-1.5 py-1 text-xs font-semibold text-ui-text-secondary hover:text-ui-text transition-colors cursor-pointer"
          >
            <FaChevronDown
              size={9}
              className={`transition-transform ${open ? "rotate-180" : ""}`}
            />
            {open ? "Hide replies" : `View ${countLabel(replies.length, "reply", "replies")}`}
          </button>
        )
      }
    >
      {open && replies.length > 0 && (
        <ul className="flex flex-col">
          {replies.map((reply) => (
            <CommentRow key={reply.id} {...row(reply)} />
          ))}
        </ul>
      )}
    </CommentRow>
  );
}

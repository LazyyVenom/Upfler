import { useState, type ReactNode } from "react";
import { Link } from "react-router-dom";
import { FaHeart, FaRegHeart, FaTrash } from "react-icons/fa";
import { UserAvatar } from "@/features/avatar/components/UserAvatar";
import ActionMenu, { type ActionMenuItem } from "@/shared/components/ActionMenu/ActionMenu";
import ConfirmDialog from "@/shared/components/ConfirmDialog/ConfirmDialog";
import SafetyMenu from "@/features/moderation/components/SafetyMenu";
import { commentAnchor, type PostComment } from "../../types/comment";
import { formatExactTime, formatRelativeTime } from "../../utils/time";
import { MentionText } from "../MentionText";

interface CommentRowProps {
  comment: PostComment;
  hasReplies?: boolean;
  isOwn: boolean;
  isLoggedIn: boolean;
  onDelete: (comment: PostComment) => Promise<boolean>;
  onReply: (comment: PostComment) => void;
  onLike: (comment: PostComment) => void;
  threadToggle?: ReactNode;
  children?: ReactNode;
}

export function CommentRow({
  comment,
  hasReplies = false,
  isOwn,
  isLoggedIn,
  onDelete,
  onReply,
  onLike,
  threadToggle,
  children,
}: CommentRowProps) {
  const [confirming, setConfirming] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const { author } = comment;
  const profilePath = `/u/${author.username}`;

  const handleDelete = async () => {
    setDeleting(true);
    const deleted = await onDelete(comment);
    if (!deleted) {
      setDeleting(false);
      setConfirming(false);
    }
  };

  const deleteItem: ActionMenuItem = {
    key: "delete",
    label: "Delete comment",
    icon: <FaTrash size={11} />,
    danger: true,
    onSelect: () => setConfirming(true),
  };

  return (
    <li id={commentAnchor(comment.id)} className={`flex gap-3 scroll-mt-20 ${comment.parent_id ? "py-1.5" : "py-3"}`}>
      <Link to={profilePath} className="shrink-0 pt-0.5">
        <UserAvatar
          src={author.avatar_url}
          name={author.name}
          username={author.username}
          size={comment.parent_id ? 24 : 32}
        />
      </Link>
      <div className="flex flex-col gap-0.5 min-w-0 flex-1">
        <div className="flex items-center justify-between gap-2 min-w-0">
          <div className="flex items-baseline gap-1.5 min-w-0 text-xs">
            <Link
              to={profilePath}
              className="font-semibold text-sm lg:text-xs text-ui-text hover:text-ui-accent transition-colors truncate"
            >
              {author.name}
            </Link>
            <Link
              to={profilePath}
              className="text-ui-text-muted hover:text-ui-text transition-colors truncate"
            >
              @{author.username}
            </Link>
            <span className="text-ui-text-muted shrink-0">&middot;</span>
            <span
              title={formatExactTime(comment.created_at)}
              className="text-ui-text-muted shrink-0 whitespace-nowrap"
            >
              {formatRelativeTime(comment.created_at)}
            </span>
          </div>
          {isLoggedIn && (
            <div className="shrink-0 -my-2.5 -mr-2 lg:my-0 lg:mr-0">
              {isOwn ? (
                <ActionMenu items={[deleteItem]} label="Comment actions" />
              ) : (
                <SafetyMenu
                  username={author.username}
                  commentId={comment.id}
                  leadingItems={comment.can_delete ? [deleteItem] : []}
                />
              )}
            </div>
          )}
        </div>
        <MentionText
          text={comment.content}
          mentions={comment.mentions}
          className="text-[15px] lg:text-sm text-ui-text leading-relaxed"
        />
        <div className="flex items-center gap-4">
          {(isLoggedIn || comment.likes_count > 0) && (
            <button
              type="button"
              disabled={!isLoggedIn}
              aria-pressed={comment.liked}
              aria-label={`Like ${author.name}'s comment`}
              onClick={() => onLike(comment)}
              className={`flex items-center gap-1.5 py-1 text-xs font-semibold tabular-nums transition-colors enabled:cursor-pointer enabled:hover:text-ui-text ${
                comment.liked ? "text-ui-text" : "text-ui-text-muted"
              }`}
            >
              {comment.liked ? <FaHeart size={12} /> : <FaRegHeart size={12} />}
              {comment.likes_count > 0 && comment.likes_count}
            </button>
          )}
          {isLoggedIn && (
            <button
              type="button"
              onClick={() => onReply(comment)}
              aria-label={`Reply to ${author.name}`}
              className="py-1 text-xs font-semibold text-ui-text-muted hover:text-ui-text transition-colors cursor-pointer"
            >
              Reply
            </button>
          )}
          {threadToggle}
        </div>
        {children}
      </div>
      {confirming && (
        <ConfirmDialog
          title="Delete this comment?"
          description={hasReplies ? "Its replies will be deleted too." : undefined}
          confirmLabel="Delete"
          busy={deleting}
          onConfirm={() => void handleDelete()}
          onClose={() => setConfirming(false)}
        />
      )}
    </li>
  );
}

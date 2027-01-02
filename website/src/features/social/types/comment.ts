export interface CommentAuthor {
  username: string;
  name: string;
  avatar_url: string | null;
  level: number;
  tier_name: string;
}

export interface PostComment {
  id: string;
  post_id: string;
  parent_id: string | null;
  content: string;
  mentions: string[];
  created_at: string;
  author: CommentAuthor;
  can_delete: boolean;
  likes_count: number;
  liked: boolean;
  sending?: boolean;
}

export type CommentLikes = Pick<PostComment, "likes_count" | "liked">;

export interface CommentList {
  items: PostComment[];
  total: number;
}

export const COMMENT_MAX_LENGTH = 2000;

export const COMMENT_INPUT_ID = "comment-input";
export const COMMENTS_ANCHOR = "comments";

export const COMMENT_ANCHOR_PREFIX = "comment-";

export function commentAnchor(commentId: string): string {
  return `${COMMENT_ANCHOR_PREFIX}${commentId}`;
}

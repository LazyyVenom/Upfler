import { useXpDataStore } from "@/features/gamification/store/userXpStore";
import { useUserDataStore } from "@/features/profile/store/userDataStore";
import type { CommentAuthor } from "../types/comment";
import type { CreatePostData, FeedPost } from "../types/feed";

export function currentAuthor(): CommentAuthor {
  const user = useUserDataStore.getState();
  const xp = useXpDataStore.getState();
  return {
    username: user.username,
    name: [user.first_name, user.last_name].filter(Boolean).join(" "),
    avatar_url: user.avatar_url,
    level: xp.level,
    tier_name: xp.tier,
  };
}

export function draftPost(id: string, data: CreatePostData): FeedPost {
  const author = currentAuthor();
  return {
    id,
    user: {
      username: author.username,
      displayName: author.name,
      avatarUrl: author.avatar_url,
      level: author.level,
      tierName: author.tier_name,
    },
    title: data.title,
    content: data.content,
    createdAt: new Date().toISOString(),
    publishingType: data.publishingType,
    attachments: (data.attachments ?? []).map((attachment, index) => ({
      id: `${id}-${index}`,
      ...attachment,
    })),
    reactions: { fire: 0, clap: 0, rocket: 0, inspired: 0 },
    userReactions: {},
    isBookmarked: false,
    commentsCount: 0,
    mentions: [],
  };
}

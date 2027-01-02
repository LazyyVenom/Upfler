import { Button } from "@/shared/components/Button";
import { useSocialFeedStore, type OutboxPost } from "../store/socialFeedStore";
import { FeedPostCard } from "./FeedPostCard";

export function OutboxPostCard({ entry: { post, failed } }: { entry: OutboxPost }) {
  const retryPost = useSocialFeedStore((s) => s.retryPost);
  const discardPost = useSocialFeedStore((s) => s.discardPost);

  return (
    <div aria-busy={!failed}>
      <div inert className="opacity-60">
        <FeedPostCard post={post} />
      </div>
      {failed && (
        <div className="flex items-center gap-2 pb-4 lg:pt-2 lg:pb-0 lg:px-5">
          <p role="alert" className="flex-1 text-xs font-medium text-ui-danger">
            Not posted
          </p>
          <Button size="xs" variant="ghost" onClick={() => discardPost(post.id)}>
            Discard
          </Button>
          <Button size="xs" variant="secondary" onClick={() => void retryPost(post.id)}>
            Try again
          </Button>
        </div>
      )}
    </div>
  );
}

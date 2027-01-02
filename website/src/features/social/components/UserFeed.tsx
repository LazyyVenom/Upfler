import { SkeletonList } from "@/shared/components/PageSkeleton/Skeleton";
import { Fragment, useEffect } from "react";
import {
  useSocialFeedStore,
  type FeedFilterType,
} from "../store/socialFeedStore";
import { FeedPostCard } from "./FeedPostCard";
import { OutboxPostCard } from "./OutboxPostCard";
import SuggestedHabitsCard from "@/features/habits/components/SuggestedHabitsCard";
import { useSuggestedHabits } from "@/features/habits/hooks/useSuggestedHabits";
import { useUserHabitDataStore } from "@/features/habits/store/userHabitProgressStore";
import { Button } from "@/shared/components/Button";
import { UnderlineTabs, type TabItem } from "@/shared/components/Tabs";
import { FaCompass } from "react-icons/fa";
import { FailureInline } from "@/shared/components/Failure";

const SUGGESTED_COUNT = 3;
const SUGGESTIONS_AFTER_POST = 3;

function UserFeed() {
  const hasHabits = useUserHabitDataStore((s) => s.loaded && !s.error && s.user_habits.length > 0);
  const suggestedHabits = useSuggestedHabits(hasHabits, SUGGESTED_COUNT);
  const posts = useSocialFeedStore((s) => s.posts);
  const outbox = useSocialFeedStore((s) => s.outbox);
  const filter = useSocialFeedStore((s) => s.filter);
  const setFilter = useSocialFeedStore((s) => s.setFilter);
  const fetchFeed = useSocialFeedStore((s) => s.fetchFeed);
  const ensureFeed = useSocialFeedStore((s) => s.ensureFeed);
  const loading = useSocialFeedStore((s) => s.loading);
  const error = useSocialFeedStore((s) => s.error);
  const total = useSocialFeedStore((s) => s.total);
  const loadMore = useSocialFeedStore((s) => s.loadMore);

  useEffect(() => {
    void ensureFeed();
  }, [ensureFeed]);

  const showSuggestions =
    hasHabits && suggestedHabits.length > 0 && (filter === "all" || filter === "interests");
  const suggestionsIndex = Math.min(SUGGESTIONS_AFTER_POST, posts.length) - 1;

  const isEmpty = posts.length === 0 && outbox.length === 0;

  const filterTabs: TabItem<FeedFilterType>[] = [
    { key: "all", label: "All" },
    { key: "interests", label: "Interests" },
    { key: "following", label: "Following" },
    { key: "my_logs", label: "Mine" },
  ];

  return (
    <div className="w-full flex flex-col gap-2 lg:gap-4 pb-6">
      <UnderlineTabs<FeedFilterType>
        tabs={filterTabs}
        activeKey={filter}
        onChange={setFilter}
        bleed
      />

      {loading && isEmpty ? (
        <SkeletonList count={3} lines={3} />
      ) : error && isEmpty ? (
        <FailureInline bordered error={error} onRetry={() => void fetchFeed()} />
      ) : !isEmpty ? (
        <div className="w-full flex flex-col gap-4">
          <div className="w-full flex flex-col divide-y divide-ui-border lg:divide-y-0 lg:gap-4">
            {outbox.map((entry) => (
              <OutboxPostCard key={entry.post.id} entry={entry} />
            ))}
            {posts.map((post, index) => (
              <Fragment key={post.id}>
                <FeedPostCard post={post} />
                {showSuggestions && index === suggestionsIndex && (
                  <SuggestedHabitsCard
                    title="Try something new"
                    habits={suggestedHabits}
                    source="feed"
                    className="py-4 lg:p-5 lg:rounded-2xl lg:border lg:border-ui-border lg:bg-ui-surface-raised lg:shadow-2xs"
                  />
                )}
              </Fragment>
            ))}
          </div>
          {error && (
            <FailureInline compact error={error} onRetry={() => void (posts.length > 0 ? loadMore() : fetchFeed())} />
          )}
          {posts.length < total && !error && (
            <Button
              size="xs"
              variant="outline"
              disabled={loading}
              onClick={() => void loadMore()}
              className="self-center"
            >
              Load more
            </Button>
          )}
        </div>
      ) : (
        <div className="w-full rounded-2xl border border-ui-border bg-ui-surface-raised p-10 flex flex-col items-center justify-center text-center gap-3 shadow-xs">
          <div className="w-14 h-14 rounded-2xl bg-ui-surface border border-ui-border flex items-center justify-center text-2xl text-ui-text-muted">
            <FaCompass />
          </div>
          <h3 className="font-semibold text-base text-ui-text-heading">
            {filter === "my_logs"
              ? "You haven't posted any updates yet"
              : filter === "interests"
                ? "No posts in your interests yet"
                : "No feed activity here yet"}
          </h3>
        </div>
      )}
    </div>
  );
}

export default UserFeed;

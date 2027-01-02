import { useCallback, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import UnderlineTabs, { type TabItem } from "@/shared/components/Tabs/UnderlineTabs";
import { PeopleList } from "@/features/social/components/PeopleList";
import { listFollows, type FollowListMode } from "@/features/social/services/followsApi";
import { FailureView } from "@/shared/components/Failure";
import { usePageMeta } from "@/shared/seo/usePageMeta";
import { isUsername } from "@/core/api/path";

const TABS: TabItem<FollowListMode>[] = [
  { key: "followers", label: "Followers" },
  { key: "following", label: "Following" },
];

interface FollowListPageProps {
  mode: FollowListMode;
}

function FollowListView({ mode }: FollowListPageProps) {
  const { username = "" } = useParams<{ username: string }>();
  const navigate = useNavigate();
  const [missing, setMissing] = useState(false);
  const fetchPage = useCallback((page: number) => listFollows(username, mode, page), [username, mode]);
  const onMissing = useCallback(() => setMissing(true), []);

  usePageMeta({
    title: `${mode === "followers" ? "Followers of" : "People followed by"} @${username} \u00b7 UpFler`,
    description: `${mode === "followers" ? "People following" : "People followed by"} @${username} on UpFler, the free habit tracker and progress-sharing app.`,
    path: `/u/${username}/${mode}`,
    type: "profile",
  });

  if (missing) return <FailureView variant="panel" kind="notFound" />;

  return (
    <div className="w-full flex-1 min-w-0 lg:h-full px-4 pt-4 pb-6 sm:px-5 lg:p-5 lg:rounded-2xl lg:border lg:border-ui-border lg:bg-ui-surface lg:overflow-y-auto lg:shadow-2xs flex flex-col gap-3.5">
      <div className="flex items-center gap-2 border-b border-ui-border pb-3">
        <Link
          to={`/u/${username}`}
          className="text-lg sm:text-xl font-bold text-ui-text-heading truncate hover:text-ui-accent transition-colors"
        >
          @{username}
        </Link>
      </div>

      <UnderlineTabs<FollowListMode>
        tabs={TABS}
        activeKey={mode}
        onChange={(key) => navigate(`/u/${username}/${key}`)}
        size="sm"
      />

      <PeopleList
        key={`${username}/${mode}`}
        fetchPage={fetchPage}
        source="follow_list"
        emptyText={mode === "followers" ? "No followers yet" : "Not following anyone yet"}
        onMissing={onMissing}
      />
    </div>
  );
}

function FollowListPage({ mode }: FollowListPageProps) {
  const { username = "" } = useParams<{ username: string }>();
  if (!isUsername(username)) return <FailureView variant="panel" kind="notFound" />;
  return <FollowListView key={username} mode={mode} />;
}

export default FollowListPage;

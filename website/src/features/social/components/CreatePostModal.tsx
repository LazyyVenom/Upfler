import { useEffect, useMemo, useState, type FormEvent } from "react";
import { FaChevronDown, FaGlobeAmericas, FaPlus, FaUserFriends } from "react-icons/fa";
import { getApiError } from "@/core/api/errors";
import { track } from "@/lib/analytics";
import { Button } from "@/shared/components/Button";
import Modal from "@/shared/components/Modal/Modal";
import { SegmentedToggle } from "@/shared/components/Tabs";
import { PublishingType } from "@/shared/types/publishing_types";
import { fetchPostSuggestions } from "../services/socialApi";
import { useSocialFeedStore } from "../store/socialFeedStore";
import type { PostAudience } from "../types/feed";
import {
  MAX_ATTACHMENTS,
  canAttach,
  choicesForAudience,
  isNarrower,
  selectedItems,
  shareableFirst,
  suggestionItem,
  type ComposerChoices,
  type ComposerItem,
} from "../utils/composer";
import AttachmentSearch from "./AttachmentSearch";
import ComposerChip from "./ComposerChip";
import PostDetails from "./PostDetails";

const AUDIENCES = [
  { key: PublishingType.PUBLIC, label: "Public", icon: <FaGlobeAmericas size={12} /> },
  { key: PublishingType.FRIENDS, label: "Friends", icon: <FaUserFriends size={12} /> },
];

const LINK_BUTTON =
  "inline-flex items-center gap-2 min-h-9 text-sm font-medium text-ui-text-muted hover:text-ui-text transition-colors cursor-pointer";

export function CreatePostModal({ onClose }: { onClose: () => void }) {
  const addPost = useSocialFeedStore((s) => s.addPost);
  const [title, setTitle] = useState("");
  const [content, setContent] = useState("");
  const [detailsOpen, setDetailsOpen] = useState(false);
  const [searching, setSearching] = useState(false);
  const [audience, setAudience] = useState<PostAudience>(PublishingType.PUBLIC);
  const [items, setItems] = useState<ComposerItem[]>([]);
  const [choices, setChoices] = useState<ComposerChoices>({});
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let cancelled = false;
    const opened = (count: number) => track("post_composer_opened", { suggested_count: count });
    fetchPostSuggestions()
      .then((found) => {
        if (cancelled) return;
        setItems((current) => [...found.map(suggestionItem), ...current]);
        opened(found.length);
      })
      .catch(() => {
        if (!cancelled) opened(0);
      });
    return () => {
      cancelled = true;
    };
  }, []);

  const shown = shareableFirst(
    items.filter((item) => canAttach(item, audience)),
    audience,
  );
  const selected = selectedItems(items, choices, audience);
  const selectedKeys = new Set(selected.map((item) => item.key));
  const itemKeys = useMemo(() => new Set(items.map((item) => item.key)), [items]);
  const full = selected.length >= MAX_ATTACHMENTS;
  const canPost = Boolean(title.trim() || content.trim() || selected.length > 0);

  const changeAudience = (next: PostAudience) => {
    setChoices(choicesForAudience(items, choices, next));
    setAudience(next);
  };

  const pick = (item: ComposerItem) => {
    if (!itemKeys.has(item.key)) setItems([...items, item]);
    setChoices({ ...choices, [item.key]: true });
    setSearching(false);
  };

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    if (!canPost || submitting) return;
    setSubmitting(true);
    setError(null);
    try {
      await addPost({
        title: title.trim() || undefined,
        content: content.trim(),
        publishingType: audience,
        attachments: selected.map((item) => item.input),
        todayCount: selected.filter((item) => item.today).length,
      });
      onClose();
    } catch (err) {
      setError(getApiError(err, "Could not post. Try again."));
      setSubmitting(false);
    }
  };

  return (
    <Modal onClose={onClose} title="New post" className="max-w-lg w-full text-left">
      <form onSubmit={handleSubmit} className="flex flex-col gap-4">
        <input
          type="text"
          placeholder="What did you do today?"
          aria-label="Title"
          value={title}
          maxLength={200}
          onChange={(event) => setTitle(event.target.value)}
          onKeyDown={(event) => {
            if (event.key === "Enter" && !title.trim()) event.preventDefault();
          }}
          className="w-full px-3.5 py-3 text-base bg-ui-surface-raised border border-ui-border rounded-xl text-ui-text font-semibold placeholder:font-normal placeholder:text-ui-text-muted focus:outline-hidden focus:border-ui-accent transition-colors"
        />

        {detailsOpen && <PostDetails value={content} onChange={setContent} />}

        {shown.length > 0 && (
          <div role="group" aria-label="Your progress" className="flex flex-col gap-2">
            {shown.map((item) => {
              const isSelected = selectedKeys.has(item.key);
              return (
                <ComposerChip
                  key={item.key}
                  item={item}
                  selected={isSelected}
                  hidden={isNarrower(item, audience)}
                  disabled={full && !isSelected}
                  onToggle={() => setChoices({ ...choices, [item.key]: !isSelected })}
                />
              );
            })}
          </div>
        )}

        {searching && <AttachmentSearch audience={audience} exclude={itemKeys} onPick={pick} />}

        <div className="flex flex-wrap items-center gap-x-5">
          <button
            type="button"
            aria-expanded={searching}
            disabled={full}
            onClick={() => setSearching(!searching)}
            className={`${LINK_BUTTON} disabled:opacity-50`}
          >
            <FaPlus size={11} />
            {shown.length > 0 ? "Add more" : "Add progress"}
          </button>
          <button
            type="button"
            aria-expanded={detailsOpen}
            onClick={() => setDetailsOpen(!detailsOpen)}
            className={LINK_BUTTON}
          >
            <FaChevronDown
              size={11}
              className={`transition-transform ${detailsOpen ? "rotate-180" : ""}`}
            />
            {detailsOpen ? "Hide details" : content.trim() ? "Edit details" : "Add details"}
          </button>
        </div>

        {error && (
          <p role="alert" className="text-xs text-ui-danger">
            {error}
          </p>
        )}

        <div className="flex items-center justify-between gap-3 pt-4 border-t border-ui-border">
          <SegmentedToggle<PostAudience>
            options={AUDIENCES}
            activeKey={audience}
            onChange={changeAudience}
            size="sm"
            ariaLabel="Audience"
          />
          <Button type="submit" size="sm" isLoading={submitting} disabled={!canPost}>
            Post
          </Button>
        </div>
      </form>
    </Modal>
  );
}

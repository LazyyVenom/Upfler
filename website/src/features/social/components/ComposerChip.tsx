import { FaCheck, FaLock, FaPlus } from "react-icons/fa";
import { StreakBadge } from "@/shared/components/Badge";
import type { ComposerItem } from "../utils/composer";
import AttachmentIcon from "./AttachmentIcon";

interface ComposerChipProps {
  item: ComposerItem;
  selected: boolean;
  hidden: boolean;
  disabled: boolean;
  onToggle: () => void;
}

export default function ComposerChip({
  item,
  selected,
  hidden,
  disabled,
  onToggle,
}: ComposerChipProps) {
  return (
    <button
      type="button"
      role="checkbox"
      aria-checked={selected}
      disabled={disabled}
      onClick={onToggle}
      className={`w-full flex items-center gap-2.5 min-h-11 px-3.5 py-2 rounded-xl border text-left text-sm transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-default ${
        selected
          ? "border-ui-border-bold bg-ui-surface-raised text-ui-text"
          : "border-ui-border text-ui-text-muted hover:text-ui-text hover:border-ui-border-bold"
      }`}
    >
      <AttachmentIcon type={item.input.attachment_type} />
      <span className="min-w-0 truncate font-semibold">{item.label}</span>
      <StreakBadge streak={item.input.snapshot_data?.streak_days} size="xs" />
      {hidden && (
        <FaLock size={10} className="shrink-0 text-ui-text-muted" title="Not public" />
      )}
      <span className="ml-auto shrink-0 text-xs tabular-nums text-ui-text-muted">
        {item.detail}
      </span>
      <span
        aria-hidden="true"
        className={`shrink-0 size-5 rounded-full flex items-center justify-center ${
          selected ? "bg-ui-bold text-ui-text-inverse" : "border border-ui-border-bold"
        }`}
      >
        {selected ? <FaCheck size={9} /> : <FaPlus size={8} />}
      </span>
    </button>
  );
}

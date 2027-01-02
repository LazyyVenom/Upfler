import type { ReactNode } from "react";
import type { ToastAction } from "@/shared/store/toastStore";

interface ToastProps {
  icon?: ReactNode;
  text: string;
  action?: ToastAction;
}

export function Toast({ icon, text, action }: ToastProps) {
  return (
    <div className="flex items-center gap-2 rounded-xl border border-ui-border bg-ui-surface-overlay px-3 py-2 text-xs font-medium text-ui-text shadow-2xs">
      {icon && <span className="shrink-0 text-ui-text-muted">{icon}</span>}
      <span className="tabular-nums">{text}</span>
      {action && (
        <button
          type="button"
          onClick={action.onClick}
          className="pointer-events-auto shrink-0 -my-2 -mr-3 min-h-11 lg:min-h-9 px-3 font-semibold text-ui-accent hover:text-ui-accent-hover transition-colors cursor-pointer"
        >
          {action.label}
        </button>
      )}
    </div>
  );
}

import { useEffect } from "react";
import { AnimatePresence, motion } from "motion/react";
import {
  ACTION_TOAST_DURATION_MS,
  TOAST_DURATION_MS,
  useToastStore,
  type ToastAction,
} from "@/shared/store/toastStore";
import { Toast } from "./Toast";

function useAutoDismiss(id: string, duration: number) {
  const dismiss = useToastStore((s) => s.dismiss);
  useEffect(() => {
    const timer = setTimeout(() => dismiss(id), duration);
    return () => clearTimeout(timer);
  }, [id, duration, dismiss]);
}

interface ToastEntryProps {
  id: string;
  icon?: React.ReactNode;
  text: string;
  action?: ToastAction;
}

function ToastEntry({ id, icon, text, action }: ToastEntryProps) {
  const dismiss = useToastStore((s) => s.dismiss);
  useAutoDismiss(id, action ? ACTION_TOAST_DURATION_MS : TOAST_DURATION_MS);
  return (
    <Toast
      icon={icon}
      text={text}
      action={
        action && {
          label: action.label,
          onClick: () => {
            dismiss(id);
            action.onClick();
          },
        }
      }
    />
  );
}

export function ToastViewport() {
  const toasts = useToastStore((s) => s.toasts);

  return (
    <div className="pointer-events-none fixed bottom-above-tabbar right-4 lg:bottom-4 z-[100] flex flex-col items-end gap-2">
      <AnimatePresence>
        {toasts.map((toast) => (
          <motion.div
            key={toast.id}
            layout
            initial={{ opacity: 0, y: 12 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: 12 }}
            transition={{ duration: 0.18 }}
          >
            <ToastEntry id={toast.id} icon={toast.icon} text={toast.text} action={toast.action} />
          </motion.div>
        ))}
      </AnimatePresence>
    </div>
  );
}

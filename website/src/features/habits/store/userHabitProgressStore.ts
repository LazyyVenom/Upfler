import { create } from "zustand";
import api, { endpoints } from "@/core/api/client";
import { getWithPrefetch } from "@/core/api/prefetch";
import { createFreshness } from "@/core/api/freshness";
import type { UserHabitProgress } from "@/features/habits/types/habits";
import { getApiError } from "@/core/api/errors";
import {
  postHabitLog,
  type HabitLogPayload,
  type HabitLogResponse,
} from "@/features/habits/services/habitLogsApi";
import {
  takeHabitTemplate,
  type TakeHabitPayload,
} from "@/features/habits/services/habitsApi";
import { registerUserScopedReset } from "@/core/session/userScope";
import { expectArray, persistStore } from "@/core/cache/dataCache";
import { apiPath } from "@/core/api/path";

export type HabitLabel = Pick<UserHabitProgress, "name" | "unit_abbreviation">;

interface UserHabitProgressState {
  user_habits: UserHabitProgress[];
  loaded: boolean;
  loading: boolean;
  error: string | null;
  fetchUserHabit: () => Promise<void>;
  ensureUserHabit: () => Promise<void>;
  saveHabit: (payload: TakeHabitPayload, label: HabitLabel) => Promise<void>;
  logHabit: (payload: HabitLogPayload) => Promise<HabitLogResponse>;
  removeHabit: (templateId: string) => Promise<void>;
  clearUserHabit: () => void;
}

const emptyUserHabit: UserHabitProgress[] = [];

let requestSeq = 0;
let listVersion = 0;
const freshness = createFreshness(60_000);

export const useUserHabitDataStore = create<UserHabitProgressState>((set, get) => {
  const applyNow = (
    change: (habits: UserHabitProgress[]) => UserHabitProgress[],
    revert: (habits: UserHabitProgress[]) => UserHabitProgress[],
  ) => {
    const version = listVersion;
    set((state) => ({ user_habits: change(state.user_habits) }));
    return () => {
      if (version === listVersion) set((state) => ({ user_habits: revert(state.user_habits) }));
    };
  };

  return {
    user_habits: emptyUserHabit,
    loaded: false,
    loading: false,
    error: null,

    ensureUserHabit: () => freshness.ensure(() => get().fetchUserHabit()),

    fetchUserHabit: async () => {
      const seq = ++requestSeq;
      set({ loading: true, error: null });
      try {
        const res = await getWithPrefetch<UserHabitProgress[]>(endpoints.habits_me);
        if (seq !== requestSeq) return;
        listVersion++;
        set({
          user_habits: Array.isArray(res.data) ? res.data : emptyUserHabit,
          loaded: true,
          loading: false,
          error: null,
        });
        freshness.markFresh();
      } catch (err) {
        if (seq !== requestSeq) return;
        set({
          error: getApiError(err, "Failed to load habits"),
          loaded: true,
          loading: false,
        });
      }
    },
    saveHabit: async (payload, label) => {
      const { template_id, ...target } = payload;
      const before = get().user_habits.find((h) => h.template_id === template_id);
      const undo = before
        ? applyNow(
            (habits) =>
              habits.map((h) => (h.template_id === template_id ? { ...h, ...target } : h)),
            (habits) => habits.map((h) => (h.template_id === template_id ? before : h)),
          )
        : applyNow(
            (habits) => [
              ...habits,
              {
                ...label,
                ...target,
                template_id,
                value: 0,
                streak: 0,
                unit_name: null,
                min_value: 0,
                saving: true,
              },
            ],
            (habits) => habits.filter((h) => h.template_id !== template_id),
          );
      try {
        await takeHabitTemplate(payload);
      } catch (err) {
        undo();
        throw err;
      }
      await get().fetchUserHabit();
    },

    logHabit: async (payload) => {
      const current = get().user_habits.find((h) => h.template_id === payload.template_id);
      const change = payload.mode === "INCREMENT" ? payload.value : payload.value - (current?.value ?? 0);
      const add = (amount: number) => (habits: UserHabitProgress[]) =>
        habits.map((h) =>
          h.template_id === payload.template_id
            ? { ...h, value: Math.max(0, h.value + amount) }
            : h,
        );
      const undo = applyNow(add(change), add(-change));
      try {
        const response = await postHabitLog(payload);
        void get().fetchUserHabit();
        return response;
      } catch (err) {
        undo();
        throw err;
      }
    },

    removeHabit: async (templateId) => {
      const without = (habits: UserHabitProgress[]) =>
        habits.filter((h) => h.template_id !== templateId);
      const index = get().user_habits.findIndex((h) => h.template_id === templateId);
      const removed = get().user_habits.slice(index, index + 1);
      const undo = applyNow(without, (habits) => [
        ...habits.slice(0, index),
        ...removed,
        ...habits.slice(index),
      ]);
      try {
        await api.delete(apiPath(endpoints.habits, templateId));
        set((state) => ({ user_habits: without(state.user_habits) }));
      } catch (err) {
        if (index !== -1) undo();
        throw err;
      }
    },

    clearUserHabit: () => {
      requestSeq++;
      listVersion++;
      freshness.invalidate();
      set({
        user_habits: emptyUserHabit,
        loaded: false,
        loading: false,
        error: null,
      });
    },
  };
});

registerUserScopedReset(() => useUserHabitDataStore.getState().clearUserHabit());

persistStore(useUserHabitDataStore, {
  name: "habits-me",
  deps: (s) => [s.user_habits],
  pick: (s) => (s.loaded ? s.user_habits : undefined),
  apply: (user_habits: UserHabitProgress[]) => ({ user_habits: expectArray(user_habits) }),
});

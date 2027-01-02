import { endpoints } from "@/core/api/endpoints";
import {
  ALL_PAGES_SIZE,
  CATEGORIES_SIZE,
  FEED_PAGE_SIZE,
  SUGGESTED_USERS_SIZE,
  TEMPLATE_SIDEBAR_PAGE_SIZE,
  USER_POSTS_PAGE_SIZE,
} from "@/core/api/pageSizes";
import { apiPath, isUsername } from "@/core/api/path";

export interface PrimeRequest {
  url: string;
  params?: Record<string, string | number | boolean | undefined>;
}

const allPages = { page: 1, size: ALL_PAGES_SIZE };

const DASHBOARD: PrimeRequest[] = [
  { url: endpoints.me },
  { url: endpoints.mine_xp },
  { url: endpoints.notifications_unread_count },
  { url: endpoints.pets_me },
];

const HOME_WIDGETS: PrimeRequest[] = [
  { url: endpoints.habits_me },
  { url: endpoints.goals_me, params: allPages },
  { url: endpoints.tasks_me, params: allPages },
  { url: endpoints.suggested_users, params: { size: SUGGESTED_USERS_SIZE } },
];

const PAGES: Record<string, PrimeRequest[]> = {
  "/home": [
    { url: endpoints.social_feed, params: { filter: "all", page: 1, size: FEED_PAGE_SIZE } },
  ],
  "/habits": [
    { url: endpoints.habits_me },
    { url: endpoints.categories, params: { size: CATEGORIES_SIZE } },
    { url: endpoints.habits_templates_me, params: allPages },
    { url: endpoints.habits_templates, params: { page: 1, size: TEMPLATE_SIDEBAR_PAGE_SIZE } },
  ],
  "/tasks": [{ url: endpoints.tasks_me, params: allPages }, { url: endpoints.tasks_me_stats }],
  "/pets": [{ url: endpoints.pets_species }],
  "/notifications": [],
  "/saved": [],
  "/progress": [],
  "/timer": [],
  "/learnings": [],
  "/you": [],
};

const ALIASES: Record<string, string> = { "/": "/home", "/dashboard": "/home" };

export function profileRequests(username: string): PrimeRequest[] {
  return [
    { url: apiPath(endpoints.user_profile, username) },
    {
      url: apiPath(endpoints.social_users, username, "posts"),
      params: { page: 1, size: USER_POSTS_PAGE_SIZE },
    },
  ];
}

export function primeRequests(target: string, isDesktop: boolean): PrimeRequest[] {
  const pathname = target.split(/[?#]/)[0].replace(/\/+$/, "") || "/";
  const path = ALIASES[pathname] ?? pathname;
  const page = Object.hasOwn(PAGES, path) ? PAGES[path] : null;
  if (page) {
    return [...DASHBOARD, ...page, ...(path === "/home" && isDesktop ? HOME_WIDGETS : [])];
  }
  const profile = /^\/u\/([^/]+)$/.exec(path);
  if (!profile) return [];
  const username = decodeURIComponent(profile[1]);
  return isUsername(username) ? [{ url: endpoints.me }, ...profileRequests(username)] : [];
}

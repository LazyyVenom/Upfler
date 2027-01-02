import { cancelPrefetch, prefetch } from "@/core/api/prefetch";
import { DESKTOP_QUERY } from "@/shared/utils/breakpoints";
import { primeRequests, profileRequests } from "./primeRequests";

export function primeUserProfile(username: string) {
  try {
    profileRequests(username).forEach(({ url, params }) => prefetch(url, params));
  } catch {
    return;
  }
}

export function dropUserProfilePrefetch(username: string) {
  const { url, params } = profileRequests(username)[1];
  cancelPrefetch(url, params);
}

export function primeSession(target: string) {
  try {
    if (!localStorage.getItem("access_token")) return;
    const isDesktop = window.matchMedia(DESKTOP_QUERY).matches;
    primeRequests(target, isDesktop).forEach(({ url, params }) => prefetch(url, params));
  } catch {
    return;
  }
}

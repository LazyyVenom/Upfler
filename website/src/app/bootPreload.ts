import { startEarlyRequests } from "@/core/api/earlyRequests";
import { needsProactiveRefresh } from "@/core/api/tokenClock";
import { env } from "@/core/config/env";
import { primeRequests } from "@/core/session/primeRequests";
import { DESKTOP_QUERY } from "@/shared/utils/breakpoints";
import { initialRouteModules } from "./initialRoute";

declare const __ROUTE_CHUNKS__: Record<string, string[]>;

function readToken(): string | null {
  try {
    return localStorage.getItem("access_token");
  } catch {
    return null;
  }
}

const token = readToken();

const files = new Set(
  (initialRouteModules(location.pathname, Boolean(token)) ?? []).flatMap((name) => __ROUTE_CHUNKS__[name] ?? []),
);

for (const href of files) {
  const link = document.createElement("link");
  link.rel = "modulepreload";
  link.crossOrigin = "";
  link.href = href;
  document.head.appendChild(link);
}

try {
  if (token && !needsProactiveRefresh(token)) {
    const isDesktop = window.matchMedia(DESKTOP_QUERY).matches;
    startEarlyRequests(env.apiBaseUrl, token, primeRequests(location.pathname, isDesktop));
  }
} catch {
  window.__upflerEarly = null;
}

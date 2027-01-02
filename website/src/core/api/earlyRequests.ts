import type { PrimeRequest } from "@/core/session/primeRequests";
import { buildUrl } from "./http";

export interface EarlyResponse {
  data: unknown;
  status: number;
  headers: Headers;
}

interface EarlyRequests {
  token: string;
  responses: Record<string, Promise<EarlyResponse | null>>;
}

declare global {
  interface Window {
    __upflerEarly?: EarlyRequests | null;
  }
}

export function startEarlyRequests(baseURL: string, token: string, requests: PrimeRequest[]): void {
  if (window.__upflerEarly !== undefined) return;
  const responses: EarlyRequests["responses"] = {};
  for (const request of requests) {
    responses[buildUrl(request)] = fetch(buildUrl({ ...request, baseURL }), {
      headers: { Accept: "application/json, text/plain, */*", Authorization: `Bearer ${token}` },
    }).then(
      async (res) =>
        res.ok
          ? { data: (await res.json()) as unknown, status: res.status, headers: res.headers }
          : null,
    ).catch(() => null);
  }
  window.__upflerEarly = { token, responses };
}

export function takeEarlyResponse(request: PrimeRequest): Promise<EarlyResponse | null> | null {
  const early = window.__upflerEarly;
  window.__upflerEarly = early ?? null;
  if (!early) return null;
  const key = buildUrl(request);
  const response = early.responses[key];
  if (!response) return null;
  delete early.responses[key];
  const isCurrent = () => localStorage.getItem("access_token") === early.token;
  if (!isCurrent()) return null;
  return response.then((result) => (isCurrent() ? result : null));
}

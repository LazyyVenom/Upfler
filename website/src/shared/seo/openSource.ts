export const GITHUB_OWNER_URL = "https://github.com/LazyyVenom";
export const SOURCE_URL = `${GITHUB_OWNER_URL}/Upfler`;
export const SPONSOR_URL = "https://github.com/sponsors/LazyyVenom";
export const CONTRIBUTING_URL = `${SOURCE_URL}/blob/main/CONTRIBUTING.md`;

export const SOURCE_REPOS = [
  {
    name: "Website",
    stack: "React, TypeScript, Vite",
    url: `${SOURCE_URL}/tree/main/website`,
  },
  {
    name: "Backend",
    stack: "FastAPI, Postgres",
    url: `${SOURCE_URL}/tree/main/backend`,
  },
  {
    name: "Mobile & Watch",
    stack: "Flutter, SwiftUI",
    url: `${SOURCE_URL}/tree/main/mobile`,
  },
] as const;

# UpFler

UpFler is a social habit tracker. Build habits, plan your day, focus, write down what you learn, and share your progress with people who are working on themselves too. A pixel pet grows with you along the way.

- Website: [upfler.com](https://upfler.com)
- iPhone and Apple Watch: [App Store](https://apps.apple.com/app/id6840270279)
- Android: Google Play, coming soon
- Follow [@upfler](https://upfler.com/u/upfler) on UpFler for updates

This repo is the project's front page. The code lives in three repos, listed [below](#repositories).

## Features

- **Habits** with streaks and heatmaps, daily or weekly targets and units
- **Tasks** for the things you need to get done today
- **Focus timer and stopwatch**, with a full-screen pet mode that keeps you company while you work
- **Learnings** to write down and share what you learn
- **Social feed** with posts, comments and @mentions
- **Follow** people and see their progress
- **Pixel pets** to adopt and look after
- **Levels, XP and treats** that reward consistency
- **Progress analytics** for your habits and focus time
- **Apple Watch** companion for habits, tasks and focus on your wrist

## Architecture

```mermaid
flowchart LR
    subgraph Clients
        web["Website<br/>React + Vite"]
        ios["iPhone app<br/>Flutter"]
        android["Android app<br/>Flutter"]
        watch["Apple Watch<br/>SwiftUI"]
    end

    api["UpFler API<br/>FastAPI"]
    pg[("PostgreSQL")]
    redis[("Redis")]
    posthog["PostHog<br/>analytics"]
    google["Google sign-in"]
    apple["Sign in with Apple"]

    watch -- "session from paired iPhone" --> ios
    web --> api
    ios --> api
    android --> api
    watch --> api
    api --> pg
    api -.-> redis
    web -.-> posthog
    ios -.-> posthog
    android -.-> posthog
    api -.-> posthog
    api --> google
    api --> apple
    ios --> apple
```

- All clients talk to the same REST API (`api.upfler.com` in production). The API handles auth with JWT access and refresh tokens.
- PostgreSQL stores all data. Alembic manages the schema.
- Redis is part of the local stack in `docker-compose.yml`. The API doesn't need it to run today.
- Google sign-in goes through the API. Sign in with Apple is verified by the API.
- PostHog collects product analytics and, on the API, error tracking, logs and metrics. It's optional and off when no key is set.

## Repositories

| Repo | What it is | Stack |
|---|---|---|
| [Upfler_Backend](https://github.com/LazyyVenom/Upfler_Backend) | The API | Python 3.13, FastAPI, SQLAlchemy 2, Alembic, PostgreSQL, uv |
| [Upfler_ReactWeb](https://github.com/LazyyVenom/Upfler_ReactWeb) | The website and web app | React 19, TypeScript, Vite 7, Tailwind CSS v4, zustand, Vitest |
| [Upfler_Mobile](https://github.com/LazyyVenom/Upfler_Mobile) | iPhone and Android apps, Apple Watch companion | Flutter, Riverpod, go_router, dio, SwiftUI for the watch |

## Quickstart: run the whole stack locally

You need Git, Docker, [uv](https://docs.astral.sh/uv/), Node.js 20.19+ or 22.12+, and [Flutter](https://docs.flutter.dev/get-started/install) (stable). For the iOS app you need macOS with Xcode; for Android, Android Studio and JDK 17. Each repo's README has the full details.

### 1. Clone the repos

```sh
mkdir upfler && cd upfler
git clone https://github.com/LazyyVenom/Upfler.git
git clone https://github.com/LazyyVenom/Upfler_Backend.git
git clone https://github.com/LazyyVenom/Upfler_ReactWeb.git
git clone https://github.com/LazyyVenom/Upfler_Mobile.git
```

### 2. Start Postgres and Redis

```sh
cd Upfler
docker compose up -d
cd ..
```

This starts PostgreSQL 15 on `localhost:5432` (database `upfler`, user `user`, password `password`) and Redis on `localhost:6379`. These credentials are for local development only.

### 3. Run the API

```sh
cd Upfler_Backend
uv sync
cp .env.example .env
```

Edit `.env`: add `ENVIRONMENT=development`, and set `SECRET_KEY` and `SESSION_SECRET_KEY` to random values (`openssl rand -hex 32`). The other defaults work with the compose file. Then:

```sh
uv run alembic upgrade head
uv run python -m app.db.seed
uv run python -m seed_data.seed_demo
uv run python -m seed_data.seed_social
uv run uvicorn main:app --reload
```

The API runs on `http://127.0.0.1:8000`, with interactive docs at `/docs`. The demo seed creates a `demo` user and prints its password in the log, unless you set `DEMO_PASSWORD` first.

### 4. Run the website

In a new terminal:

```sh
cd Upfler_ReactWeb
npm ci
cp .env.example .env
```

Set `VITE_API_BASE_URL=http://127.0.0.1:8000` in `.env` (and `VITE_POSTHOG_KEY=` to turn analytics off), then:

```sh
npm run dev
```

Open `http://localhost:5173`. The website signs in with Google, which needs your own Google OAuth client on the API. See the website README.

### 5. Run the mobile app

In a new terminal, with an iOS simulator or Android emulator running:

```sh
cd Upfler_Mobile
flutter pub get

# iOS simulator
flutter run --dart-define=API_BASE_URL=http://localhost:8000

# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Tap "Sign in with password" and use the `demo` user.

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for how the repos fit together and where to open issues, then the CONTRIBUTING.md in the repo you want to change. Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Security

Please report vulnerabilities privately to **upfler25@gmail.com**, not in a public issue. See [SECURITY.md](SECURITY.md).

## License

UpFler is licensed under the [GNU Affero General Public License v3.0](LICENSE) (`AGPL-3.0-only`). All three code repos use the same license.

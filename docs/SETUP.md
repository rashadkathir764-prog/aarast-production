# Local setup, from a clean clone

This is the one path from `git clone` to the backend, the admin panel and the
app running on one machine, and the checks passing. Production is in
[handover/OPERATIONS.md](handover/OPERATIONS.md); every setting is named in
[handover/ENVIRONMENT.md](handover/ENVIRONMENT.md) and listed with its
meaning in `backend/.env.example`.

## Tools

| Tool | Version | For |
|---|---|---|
| Node.js | 22 (what CI uses) | backend, admin panel, the gates |
| Docker Desktop | current | PostgreSQL 16, Redis 7 and S3-compatible media, locally |
| Flutter | 3.41.7 (what CI uses) | the app |
| Android Studio | current (its `jbr`, Java 21) | Android builds and the Gradle gate |
| Git Bash (Windows) | with Git | `node scripts/gates.mjs` runs its shell steps through it |
| PowerShell | 7.2 or later (`pwsh`) | deploy, restore and settings scripts in `deploy/aws/` |
| Python | 3 | the OpenWA host guard tests |
| gitleaks | current | the secrets scan of the full gate |

On Windows, run the checks from a path that starts with `D:\` in capitals (or
`cd /d/ && cd /d/projects/aarast` in Git Bash): a lower-case drive letter
makes some backend and admin checks fail.

## 1. Local services

```bash
docker compose up -d db redis media media-init
```

The first `up` builds the two MinIO images from `deploy/media`. The database
is `localhost:5433`, Redis `localhost:6380`, media `localhost:9000` with the
`aarast-media` bucket. Their development-only credentials are in
`docker-compose.yml`; never reuse them anywhere else.

## 2. Backend

```bash
cd backend
npm ci
cp .env.example .env
```

In `.env`, set at least:

- `DATABASE_URL` to the compose database (`postgresql://aarast:<the compose
  password>@localhost:5433/aarast?schema=public`);
- `JWT_SECRET`, `AUTH_LOGIN_THROTTLE_PEPPER`, `CONTRIBUTION_ACTOR_REF_SECRET`
  to random strings of 32 characters or more;
- `AUTH_OTP_MODE=dev` and `AUTH_DEV_OTP_CODE` (the code every phone gets
  locally; production refuses dev mode at start);
- the `AARAST_MEDIA_*` values to the compose media service
  (`http://localhost:9000`, bucket `aarast-media`, the access key and secret
  `media-init` creates in `docker-compose.yml`, `AARAST_MEDIA_FORCE_PATH_STYLE=true`);
- `REDIS_URL=redis://localhost:6380`;
- leave `CORS_ORIGINS` empty: development then accepts any `localhost` or
  `127.0.0.1` port, the admin panel's included.

Then:

```bash
npx prisma migrate deploy
DEMO_PASSWORD='<12 characters or more>' npm run seed   # demo accounts: docs/qa/DEMO_DATA.md
npm run start:dev                                      # http://127.0.0.1:3115
```

The demo seed refuses `NODE_ENV=production` and any database that is not
local. `GET /ready/core` answers 200 once the database, Redis and media are
up.

## 3. Admin panel

```bash
cd admin-web
npm ci
npm run dev          # http://127.0.0.1:5174, calls http://127.0.0.1:3115
```

`VITE_API_BASE_URL` points it at another backend.

## 4. The app

```bash
cd mobile
flutter pub get
flutter run --dart-define=AARAST_API_BASE_URL=http://10.0.2.2:3115   # Android emulator
```

On a phone over USB, run `adb reverse tcp:3115 tcp:3115` and use
`http://127.0.0.1:3115`. Push notifications, Google sign-in and crash
reporting need their own defines (handover/ENVIRONMENT.md); without them the
app runs and hides those features.

## 5. Checks

```bash
node scripts/gates.mjs --quick                 # before a commit
node scripts/gates.mjs --quick --only mobile   # one area: backend, admin, mobile, root
node scripts/gates.mjs --full --strict         # before a merge into main
```

The full gate needs Docker (the smoke suites start their own databases),
Java on `PATH` (Android Studio's `jbr/bin`) for the Gradle check, and
gitleaks. What each gate runs is in [qa/README.md](qa/README.md); the
end-to-end walks on the real app are in [qa/JOURNEY_WALKS.md](qa/JOURNEY_WALKS.md).

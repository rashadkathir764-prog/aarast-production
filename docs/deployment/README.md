# Deployment

Production runs on Rashad's own server (rk-server) under Dokploy, linked to GitHub and deployed automatically from `main` (D191, 2026-12-07): `deploy/dokploy/`, domains `aarast-api`, `aarast-admin`, `aarast` and `aarast-media` on `shadowgardn.com`, a fresh database. The AWS host in Frankfurt (`deploy/aws/`) was the interim host and stays as reference until its account closes. How to back up and restore is in [`docs/handover/OPERATIONS.md`](../handover/OPERATIONS.md). Variable names are in [`docs/handover/ENVIRONMENT.md`](../handover/ENVIRONMENT.md).

## Dokploy (D191)

How a release reaches the server: a merge into `main` runs CI; when CI passes, `.github/workflows/release-dokploy.yml` builds the backend, admin and public-site images from that commit, scans them, pushes them to the repository's `ghcr.io` packages, runs the restore drill (the live release's schema, dumped and restored, takes the new migrations twice), and commits their digests to `deploy/dokploy/release.env`, only for a commit on `main` and never over a newer release. Dokploy watches that file only, pulls each image by digest and starts it. The server builds nothing, and its secrets never leave Dokploy. Rollback: revert the `release.env` commit. The three packages (`aarast-api`, `aarast-admin`, `aarast-site`) carry the repository as their source label, so they are linked before their first publish and take the repository's visibility. The repository is public, so they are public too (Rashad, 2026-12-07: the code is open anyway and the images hold no secret), and the server pulls them without a registry login. If the repository turns private, the job stops before and after each push when an anonymous reader can list a package; a public package cannot become private again, so its owner deletes it in the package settings. The first name, `aarast-backend`, was deleted on 2026-12-07.

One-time setup on rk-server (by Rashad or the person he trusts; the agent cannot write on the server):

1. DNS: `aarast-api`, `aarast-admin`, `aarast` and `aarast-media` `.shadowgardn.com` already resolve to `81.17.102.27` (checked 2026-12-07); nothing to change.
2. Keep the running OpenWA: the containers `aarast-full-staging-openwa-test-release-openwa-1` and `...-openwa-credential-rotator-1`, the folders `/var/lib/aarast-full-staging-openwa-test` and `/var/lib/aarast-staging-test/cutover-625c6569`, and the network `aarast_full_staging_openwa_test_release_transport`. Everything else of the old Aarast copy can go.
3. Nothing: the stack creates the `aarast-monitoring` network itself; the monitoring stack joins it.
4. Nothing while the repository is public: the packages are public. If it turns private, Dokploy's owner adds Settings → Registry: `ghcr.io`, the GitHub user name, and a classic token with `read:packages` only.
5. Dokploy → a project → Create Service → Compose, source GitHub, repository `aarast-production`, branch `main`, compose path `./deploy/dokploy/docker-compose.yml`. Auto Deploy on, and Watch Paths `deploy/dokploy/release.env`, so only a release deploys.
6. Its Environment: `node deploy/dokploy/scripts/generate-env.mjs <file outside the repository>` writes every value of `deploy/dokploy/.env.example` with new strong secrets (nothing reused from AWS) and prints names only; paste the file's content, and keep the file private. It refuses to overwrite: new secrets would lock the backend out of a deployed database. Not the image ids: they come from `release.env`. Created on 2026-12-07 as `D:\projects\aarast-backups\dokploy\production.env`; the project «Aarast» and its Compose service (steps 5 and 7) exist.
7. Advanced → Command, with `-p` set to the service's own App Name (Dokploy finds the containers, their logs and terminal by that project name; `aarast` hid them until 2026-12-07): `compose -p aarast-aarast-q2hlvg -f ./deploy/dokploy/docker-compose.yml --env-file ./deploy/dokploy/.env --env-file ./deploy/dokploy/release.env up -d --remove-orphans`. Dokploy writes its environment to `.env` beside the compose file; if the first deploy says an `AARAST_*_IMAGE_ID` is required, the `.env` is elsewhere and this path is the one to fix.
8. Domains are in the compose labels (Traefik on `dokploy-network`, Let's Encrypt), not in Dokploy's Domains tab: add none there.
9. Deploy once, then check `https://aarast-api.shadowgardn.com/ready`, and create the first administrator (below, «Admin accounts»).

## Folders

| Folder | Use |
|---|---|
| `deploy/dokploy/` | Production on rk-server under Dokploy (D191), `release.env` written by CI |
| `deploy/aws/` | The interim AWS stack and `release.ps1`, reference until the account closes |
| `deploy/public-site/` | The public site image: privacy, support, invites, guest RSVP |
| `deploy/media/` | Bucket setup and media rules |
| `deploy/monitoring/` | Monitoring stack |
| `deploy/openwa-otp-lab/`, `deploy/openwa-otp-staging/` | WhatsApp code transport, see [OPENWA_OTP_MVP.md](OPENWA_OTP_MVP.md) |
| `deploy/staging/` | Full staging candidate, checked by CI, not deployed |

## Release rules

- On Dokploy a release is the `release.env` commit CI makes (above). On AWS, `deploy/aws/release.ps1 -Run <id>` shipped the images the `Release images` workflow built from a commit CI passed, each checked on the host against its recorded digest (RA-OP-25). The host builds nothing; uncommitted work does not ship.
- `deploy/aws/host/rollback.sh` refuses a rollback over a migration the older release cannot live with (RA-BE-146); Postgres archives its WAL and `deploy/aws/host/pitr-restore.sh` recovers to a chosen second in a scratch instance (RA-BE-147).
- Take a manual database backup before any release with a migration.
- Published migrations never change. Their fingerprints are pinned in `backend/architecture/published-migrations.json`.
- A release is not done without checking `/ready` afterwards.
- Never write real secrets into Markdown.

## Health

- `GET /live` checks that the API process can serve HTTP.
- `GET /ready` checks PostgreSQL, Redis, media and OpenWA. It returns names, status and latency only, and fails with `503`. A stopped OpenWA fails `/ready` even when everything else is fine.
- `GET /ready/core` checks PostgreSQL, Redis and media only. It is the host's health check, so an OpenWA outage neither marks the backend unhealthy nor fails a release.

## OTP

`AUTH_OTP_MODE=openwa` is the risk-accepted transport today, through a restricted tunnel to OpenWA. Meta verification was rejected, so `AUTH_OTP_MODE=whatsapp` is not in use. The API refuses to boot with an incomplete channel.

## Admin accounts

`npm run prod:provision-admin` from the backend runtime (a shell on the server, with the database's own credentials; there is no HTTP path) creates an administrator, sets an administrator's role, or rotates a password. It takes `PROVISION_ADMIN_PHONE`, `PROVISION_ADMIN_ROLE` (`SUPER_ADMIN`, `OPERATIONS`, `MODERATOR` or `SUPPORT`, always named), `PROVISION_ADMIN_PASSWORD`, `PROVISION_ADMIN_NAME` and `PROVISION_ADMIN_CONFIRM=PROVISION_AARAST_ADMIN` as one-time inputs, which never stay in the persistent environment. A new account needs a password; an existing administrator keeps the password and name when they are left out, so a role change does not rotate them. The last active `SUPER_ADMIN` is never demoted. Every run ends the account's sessions, so the new role applies at its next sign-in.

## Media

Chat images stay private and open only through short signed links. Anonymous reads are limited to the public prefixes: `user-avatar/`, `provider-logo/`, `provider-cover/`, `service-image/` and `provider-portfolio/` (D62: a work photo is listed only after review). The guest invitation card photo (`guest-invitation-card/`) is private too: the guest reads it through `GET /api/v1/public/rsvp/:token/card-photo`, a redirect to a short signed link, and the plan's members through the card's `photoReadUrl`.

## Guest RSVP

The public site serves `/rsvp/<token>`, and the edge proxy forwards `/api/v1/public/rsvp/*` on the same host to the backend (`deploy/aws/Caddyfile`). The page's head carries the link's own Open Graph tags: nginx includes `GET /api/v1/public/rsvp/:token/preview` through SSI (`deploy/public-site/nginx.conf`), and a dead link or an unreachable backend leaves the page's generic tags.

## Link origin

On Dokploy (D191) the links use the real domain: `AARAST_PUBLIC_ORIGIN=https://aarast.shadowgardn.com`, and the site's host sends `/api/v1/public/rsvp/` and `/api/v1/public/account-deletion/` to the backend through the backend's Traefik labels. What follows describes the AWS host. `sslip.io` names do not resolve on many networks in Yemen, so every link the server writes (guest RSVP links and participant invitation links) uses `INVITE_PUBLIC_ORIGIN`, which `deploy/aws/compose.yml` takes from one host variable, `AARAST_PUBLIC_ORIGIN`, and defaults to `https://${AARAST_DIRECT_API_IP}` (`https://3.121.198.183`). Caddy serves the public pages on that IP as well as on `AARAST_SITE_HOST`: `/rsvp/*`, `/invites/*`, `/.well-known/*`, the privacy, terms, support and download pages and their assets. Every other path on the IP stays the API, and the `api.`, `admin.` and sslip site names keep working. When the real domain exists, set `AARAST_PUBLIC_ORIGIN=https://<domain>` in the host environment, point `AARAST_SITE_HOST` at that domain so Caddy holds its certificate, and redeploy.

Android App Link verification is for domain names, so a participant link on the IP is expected to open the invite page in the browser (not yet tried on a device), whose button hands it to the app through `aarast://open/invites/TOKEN`.

## Mobile release

Release builds need a public `https://` API origin. Android needs the real upload keystore through `key.properties`, and the four `AARAST_FIREBASE_*` values as private build inputs. Sentry runs from the build defines `AARAST_SENTRY_DSN`, `AARAST_ENVIRONMENT`, `AARAST_SENTRY_TRACES_SAMPLE_RATE` and `SENTRY_RELEASE`; an empty DSN turns it off. See [STORE_RELEASE.md](STORE_RELEASE.md).

Push stays off unless `PUSH_NOTIFICATIONS_ENABLED=true`, which needs `FIREBASE_PROJECT_ID` and private service-account credentials.

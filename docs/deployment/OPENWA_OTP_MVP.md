# Temporary OpenWA OTP MVP Gate

Snapshot date: 2026-08-11

This is a temporary, risk-accepted MVP transport. Meta Cloud API remains the
target production channel. OpenWA is unofficial and may be blocked by WhatsApp;
it must use a dedicated disposable number and must never be presented as a
zero-risk replacement for Meta.

## Current Production Exception

The deployed Backend currently reports `AUTH_OTP_MODE=openwa` and remains
healthy, but no final evidence records the complete real-device OTP delivery and
verification, history/privacy inspection, disconnect recovery, accelerated
credential rotation, or 24-hour stability gate below. This is an unaccepted
operational exception, not proof that OpenWA is production-approved.

Freeze wider OTP and Admin login rollout until the manual acceptance gate passes
and is recorded. If the gate cannot be completed, switch to `disabled` or the
approved Meta `whatsapp` channel; do not compensate with development echo codes
or a mobile fallback.

## Non-Negotiable Source Gate

- Pin the reviewed OpenWA source tag and commit. Do not deploy `latest`.
- Build an Aarast-owned image from that source; do not trust an unreviewed
  third-party image.
- The stock `POST .../messages/send-text` endpoint is forbidden for OTP because
  it persists the message body and recipient in OpenWA history.
- The hardened fork must implement two private external-service capabilities:
  `send-transient-text` below the selected session's message resource and
  `otp-readiness` below the selected session resource. They are OpenWA routes,
  not Aarast controller routes.
- Transient delivery must bypass database/message-history persistence, plugins,
  webhooks, request-body logs, audit bodies, and failure payloads. It must also
  suppress any engine event that would re-persist the same outgoing message.
- A successful transient response must contain a non-empty `messageId` and
  `deliveryStatus: "DELIVERED"` only after WhatsApp reports the device-delivery
  acknowledgement. A send result or `SENT` acknowledgement alone is not
  success. A 503 body may expose only the stable codes `NOT_ATTEMPTED`,
  `REJECTED`, or `DELIVERY_UNCERTAIN`; it must never expose the recipient, body,
  Chromium error, or WhatsApp internals.
- The hardened adapter must address the normalized phone `@c.us` identifier
  first so a new recipient does not depend on an existing local contact/LID
  mapping. It may retry once through the canonical `@lid` only for the explicit
  `No LID for user` rejection. Ambiguous delivery outcomes must never trigger a
  second send. It must use `waitUntilMsgSent`, bound every wait, and
  force-recover Chromium only after a real timeout/unresponsive signal.
- Source tests and a live history query must prove a unique OTP marker is absent
  after delivery. Deleting a stored row after sending does not satisfy this
  requirement.

The approved steady state before those gates pass is
`AUTH_OTP_MODE=disabled` or `whatsapp`. The current `openwa` selection is the
documented exception above and must not be treated as accepted. Aarast readiness
deliberately reports `openwa: down` against an ordinary upstream instance.

## Aarast Runtime Contract

Set secrets only in the deployment secret store:

- `AUTH_OTP_MODE=openwa`
- `OPENWA_BASE_URL` — private service URL; internal HTTP or public HTTPS only.
- `OPENWA_CREDENTIAL_FILE` — absolute path to the backend-specific,
  session-scoped credential file. The file contains the session id, key id,
  key, and expiry, is mounted read-only, and is re-read for every delivery.
- `OPENWA_AUDIT_API_KEY` — operator-only key used solely by the explicit
  real-send smoke to prove that no message row was persisted. Never give this
  key to the Aarast backend container; it keeps only its session-scoped
  `transient_sender` key.
- `OPENWA_OTP_TIMEOUT_MS=15000`
- `OTP_GLOBAL_DAILY_LIMIT=150`
- `OPENWA_BREAKER_FAILURES_TO_OPEN` — optional, default `3`, integer 1-20:
  consecutive channel failures that open the circuit breaker (D160 step 2).
- `OPENWA_BREAKER_COOL_DOWN_MS` — optional, default `30000`, integer
  5000-600000: how long the open breaker refuses before a ready readiness
  answer (the 30-second poll, or a request's own probe) may close it. A
  malformed value of either stops the boot.

The backend applies PostgreSQL-backed atomic quotas before delivery:

- one request per phone per 60 seconds;
- five per phone per hour and ten per phone per day;
- ten per IP per ten minutes and fifty per IP per day;
- a deployment-wide daily ceiling, initially 150.

Only HMAC digests are stored in `OtpDispatchQuota`; raw phone and IP values are
not persisted by the limiter. A delivery that was certainly not attempted gives
its quota back (D160 step 2); rejected and uncertain deliveries still consume
it.

### Channel failures and the circuit breaker (D160 step 2)

Each send is classified by what the channel did:

- `NOT_ATTEMPTED` — the connection never opened (`ECONNREFUSED`, `ENOTFOUND`,
  `EAI_AGAIN`, host or network unreachable, connect timeout), OpenWA answered
  `NOT_ATTEMPTED`, or it refused our credential (401, 403). Nothing left: the
  new code is withdrawn, the code it replaced holds again (by its id, while it
  is unexpired and unused), the quota is given back, and the person reads
  `OTP_CHANNEL_UNAVAILABLE` («لم يُرسل الرمز. رسائل واتساب متوقفة عندنا
  الآن…»), the same for every number. Invites answer «copy the link». No
  cause the person asking can steer reaches this class, which is why the
  refund is whole: a 404 stays a rejection, since nothing in this repository
  proves the fork's 404 means only our own session or route.
- `UNCERTAIN` — the connection broke after it opened (a reset, «other side
  closed»), our own timeout, OpenWA's `DELIVERY_UNCERTAIN`, or an unknown or
  malformed 5xx. Unchanged: the code stays valid, the quota stays spent, «قد
  يستغرق وصول الرمز لحظات».
- `REJECTED` — OpenWA refused this recipient (any other 4xx, or 5xx
  `REJECTED`). Unchanged.

The breaker counts channel failures only: `NOT_ATTEMPTED`, and a connection
dropped with no answer at all (the SSH tunnel accepts and then closes when
OpenWA behind it is down). A recipient's rejection is an answer from a working
channel and resets the count, so nobody can open the breaker by asking codes
for numbers without WhatsApp. A bare 5xx is neutral: it neither resets nor
adds. Open, it refuses codes and invites before any quota is spent or any code
replaced.

The server also asks OpenWA's `otp-readiness` itself every 30 seconds (only
with `AUTH_OTP_MODE=openwa`, never under tests): a not-ready answer opens the
breaker with no request waiting, and a ready answer once the cool-down has
passed closes it, so the channel recovers with no traffic. A request that
arrives after the cool-down before the next reading asks readiness itself
(sends nothing); if ready, its message is the trial.

Known limits, written down rather than built (review of 2026-12-05):

- One outage can raise two alarms (two mails when it starts, two when it
  clears): `aarast-whatsapp-codes-down` (OpenWA's readiness) and
  `aarast-whatsapp-delivery-failing` (the breaker) watch the same fault from
  two sides.
- `REJECTED` counts toward `degraded`: many requests for numbers without
  WhatsApp can raise the warning (never the breaker).
- A 429 from OpenWA is a rejection of the message; that predates D160.
- The breaker and the counts are module-level singletons in one process
  (one backend instance, `compose.yml`); a second instance would keep its own.
- A send still running when the code request answers (after 4 s,
  `OTP_DELIVERY_RESPONSE_BOUND_MS`) and that ends `NOT_ATTEMPTED` afterwards
  is withdrawn and refunded late: the person was already told «قد يستغرق»
  (the uncertain answer), the code they were told about no longer works, and
  the earlier code holds again. They see no `OTP_CHANNEL_UNAVAILABLE`.

### Visibility (D160 step 1)

`/ready` with the operator token (`METRICS_TOKEN`) carries
`checks.whatsappDelivery`: `status` (`up`, `degraded`, `failing`,
`disabled`; the announced state, below), `observed` (the same judgement right
now), `breaker`, the last hour's counts by kind (`AUTH_CODE`, `INVITE_LINK`,
`SECURITY_NOTICE`) and outcome (`DELIVERED`, `UNCERTAIN`, `REJECTED`,
`NOT_ATTEMPTED`, `REFUSED`), the same for the five whole minutes before the
reading (`previousFiveMinutes`), the last 30 minutes' attempts, failures and
deliveries, and `minutesSinceLastDelivered`. No number, code or text.
`failing` is a breaker not closed; `degraded` is at least 10 attempts in 30
minutes with none delivered or over 5% failed, or any attempts in 30 minutes
with nothing delivered for 30 minutes (a hung channel on a quiet night). It
never fails `/ready`. The announced state changes at most once in ten minutes;
`status` and the `/metrics` gauge `aarast_whatsapp_channel_state` give it, so
the uptime probe's `aarast-whatsapp-delivery-failing` alarm mails once when it
starts and once when it clears (`deploy/aws/uptime.yaml`; the owner deploys
it), and one log line and Sentry message mark each change. The counts are also
on `/metrics` as `aarast_whatsapp_sends_total`.

What lasts: the backend's counts end with its process and the host's container
logs rotate (10 MB x 3), so the uptime probe writes, at each five-minute
reading, `previousFiveMinutes` by kind and outcome, the minutes since the last
delivery, the status and the breaker as one JSON line in its own CloudWatch
log (`/aws/lambda/aarast-uptime-probe`, kept until deleted). The lines add up
across readings (a missed reading loses its five minutes). Logs Insights reads
them; no extra paid metric is created.

## Infrastructure Gate

- Expose no OpenWA port publicly. Only the backend and an operator-only QR path
  may reach it.
- Use a dedicated encrypted persistent volume for WhatsApp session state.
- Disable plugins, webhooks, inbound automation, message history, and dashboard
  access not required for the OTP session.
- Use a random API key, container capability drop, read-only root filesystem
  where supported, bounded CPU/memory/PIDs, and private network egress rules.
- Back up no QR/session state to ordinary application backups.
- In the full product deployment, `/ready` must show `database`, `redis`,
  `media`, and `openwa` as `up` before enabling OTP traffic. The isolated
  OTP-only lab has no media service by design: it requires `database`, `redis`,
  and `openwa` as `up` while `media` is explicitly `disabled`.

The isolated reproducible lab is under `deploy/openwa-otp-lab/`. It binds the
operator and Aarast ports to loopback, provisions a dedicated session-scoped
`transient_sender` credential into a Docker volume, and leaves the normal
Compose/Dokploy deployment untouched.

After the local laboratory passes, `deploy/openwa-otp-staging/` is the only
approved server acceptance manifest. It exposes only the Aarast backend through
`otp-lab-api.shadowgardn.com`, keeps the OpenWA operator surface on loopback,
and issues distinct expiring transport credentials for acceptance and
production plus a separate audit credential. A scheduled reconciler validates
new credentials before atomically replacing the mounted files and retains at
most one safe previous key until expiry. A passing local run does not authorize
pointing a release APK at an ephemeral tunnel.

## Manual Acceptance Gate

The operator must scan the QR with the dedicated number, then verify:

1. one real OTP arrives and verifies;
2. a second request before 60 seconds returns `429`;
3. disconnecting the WhatsApp session makes Aarast `/ready` return `503`;
4. restarting the service automatically restores the linked session from its
   protected volume and returns `/ready` to `200` without another QR scan or a
   manual session-start request;
5. OpenWA database, history, logs, hooks, webhooks, and crash output contain
   neither the marker, recipient, nor API key;
6. source tests prove that `DELIVERED` requires the device-delivery
   acknowledgement, that sent-only acknowledgement times out as uncertain, all
   three 503 codes, missing/invalid 2xx acknowledgements, direct `@c.us`
   delivery with explicit-only `@lid` fallback, and timeout-versus-rejection
   classification;
7. reconnect/relink behavior is stable for 24 hours.
8. an accelerated rotation proves both backends adopt new, distinct files
   without restart, the previous correctly-scoped key remains temporarily
   valid, and no third active transport key accumulates.

The optional `npm run smoke:openwa-otp` gate requires
`OPENWA_SMOKE_CONFIRM=I_ACCEPT_REAL_WHATSAPP_SEND`, the transient sender key in
`OPENWA_API_KEY`, and the separate operator key in `OPENWA_AUDIT_API_KEY`. It
rejects public plaintext HTTP and performs its history read without putting the
recipient in the request URL.

## Rollout And Stop Rules

Roll out manually: internal accounts, then at most 50 OTP/day; raise to 150/day
only after seven stable days. Stop immediately on an account warning/ban,
repeated relinking, delivery failure above 5%, p95 delivery above 60 seconds,
any plaintext OTP leak, or weekly average above the approved ceiling. Switch
back by setting `AUTH_OTP_MODE=disabled` or the approved `whatsapp` channel; no
mobile release is required.

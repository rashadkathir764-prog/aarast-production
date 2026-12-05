# OpenWA host storage and recovery

Snapshot date: 2026-10-27

This runbook covers the independently linked Test Release OpenWA service on
`rk-server` and the Aarast API at `https://aarast-api.shadowgardn.com`.
AWS verification was excluded by the owner during this incident.

## Incident and recovery

After a host reboot the LUKS2 session volume and secondary backend credential
bind were absent. Docker was running against ordinary directories underneath
the missing mounts. The OpenWA HTTP health check passed with zero sessions;
the rotator could not create its lock in the root-owned replacement directory.
The backend repeatedly failed its existing credential-file startup check.
Restarting that container alone cannot restore the missing mounts.

The original LUKS2 image is preserved and its header validates. Its encrypted
contents could not be inspected without the key. Its off-host key was
not found in the current local files, relevant backups, or Recycle Bin. The
known original key path was recovered from the initial deployment record;
the key itself was randomly generated and was not printed by that deployment.
Do not format or replace the original image to work around the missing key.

The independent session archive from 2026-10-03 was verified before recovery:

- SHA-256: `95e5f9560c040198f13ff82f199565b65d736f8712d5829072f5eca0683103ed`.
- Both SQLite quick checks passed; its session database contained one session.
- The restored archive excludes only the three Chromium process-lock symlinks.
- The current stopped master-authentication database was retained separately;
  fresh scoped transport/audit keys were issued by the existing bootstrap.
- Application PostgreSQL, Redis, media, and frontend data were not restored.

The recovery image is
`/var/lib/aarast-full-staging-openwa-test/session-data-recovery-20261026.luks`.
It mounts at `/var/lib/aarast-full-staging-openwa-test/secure` through
`/dev/mapper/aarast-full-staging-openwa-recovery-20261026`, with
`nodev,nosuid,noexec`. The old image and the ordinary placeholder directory
are preserved separately. The backend credential directory is again a bind
of `secure/backend-secret`.

## Startup ownership

Use `aarast-openwa.service` for OpenWA and its credential rotator. The host
overlay disables Docker's independent restart policy for these two services.
The systemd service requires both mount units, is configured to stop with them, and
runs `openwa_storage_check.py` before every start. The checker verifies the
actual mount source, LUKS2 mapper backing file, mount flags, session database,
marker, and identical device/inode for the encrypted credential directory and
its backend bind. A marker on an ordinary filesystem is insufficient.

Installed runtime files are:

- `/usr/local/lib/aarast/openwa_storage_check.py`.
- `/usr/local/lib/aarast/openwa_image_guard.py`.
- `/var/lib/aarast-openwa-images/openwa-images.tar` and its `.sha256`
  (root only, mode `0700` folder and `0600` files).
- `/etc/aarast/openwa-host.compose.yml` (the checked-in host overlay).
- `/etc/aarast/openwa-host.env` (non-secret paths; mode `0600`).
- `/etc/systemd/system/aarast-openwa.service`.
- The systemd `.mount` units for the encrypted root and backend credential bind.

The host environment file supplies `OPENWA_SECURE_ROOT`, `OPENWA_MAPPER`,
`OPENWA_STORAGE_IMAGE`, `OPENWA_CREDENTIAL_BIND`, `OPENWA_ENV_FILE`,
`OPENWA_BASE_COMPOSE`, `OPENWA_ROUTE_COMPOSE`, and `OPENWA_HOST_COMPOSE`.
The three Compose files retain the same pinned OpenWA image, loopback-only
operator port, private network, 2 GiB memory limit and 1.5 CPU limit.
Do not change these settings as part of a storage recovery.

## Pinned images and Dokploy's cleanup

Dokploy on `rk-server` runs a Docker cleanup every night (23:50) that
removes every image no container uses. After the 2026-11-26 reboot the
volume stayed locked, OpenWA stayed stopped, and the next cleanup removed
both pinned images (`aarast-staging-openwa@sha256:c343e9…` and
`node@sha256:16e22a…`); the service then failed with `No such image` while
the session itself was intact (found 2026-11-29).

`openwa_image_guard.py` therefore runs before every start, after the storage
guard. It takes the image list from Compose itself (`config --images`) and
loads any missing image back from the root-only archive after verifying its
checksum. Each image is archived as `repo:pin-<digest>`: an image loaded
without a name in its own repository is dangling, and Docker no longer
resolves its digest reference.

The archive must follow the reviewed images. After any change of
`STAGING_OPENWA_IMAGE` or the Node digest, rewrite it: the sync below does.

## One command from the operator's Windows machine

```powershell
pwsh -File D:\projects\aarast\deploy\staging\openwa-host-sync.ps1
```

It uploads the reviewed host files (with Linux line endings) and installs
them, opens the encrypted volume with the private helper when it is locked,
streams any image the server lacks from this machine's Docker, rewrites the
image archive, starts the service until OpenWA is healthy, runs the
credential reconcile below once, and waits for the public `/ready` to return
`200`. Its server half is `openwa-host-sync.sh`, one word per step. It is
safe to run again.

## After a host reboot

The encryption key deliberately remains off-server. Unattended boot cannot
unlock this volume. Until an operator unlocks it, the host service fails
closed rather than starting against an empty ordinary directory.

On the original Windows account, run the private operator helper:

```powershell
& "$env:LOCALAPPDATA\Aarast\OpenWaRecovery-20261026\unlock-storage.ps1"
```

It decrypts `storage-key.dpapi` in memory, verifies the LUKS passphrase over
authenticated SSH, opens the mapper when needed, and starts the two mount
units. It never prints or persists the plaintext key on the server. The
folder ACL grants the current Windows account access only. A second identical
protected copy and the operator helpers are saved under
`D:\projects\aarast-backups\openwa-recovery-20261026`, with a current-user-only
ACL and a verified ciphertext checksum. DPAPI recovery depends on that Windows
account; an independently recoverable offline key backup is still an operator
responsibility. Do not delete these recovery folders during cleanup.

Then start the guarded runtime:

```sh
sudo systemctl reset-failed aarast-openwa.service
sudo systemctl start aarast-openwa.service
sudo systemctl status aarast-openwa.service --no-pager
```

After OpenWA restores its linked session, reconcile credentials through the
reviewed bootstrap, especially after a long outage. This is a server-side
shell command; it reads configuration paths without printing secret values:

```sh
sudo sh -c '
  set -eu
  . /etc/aarast/openwa-host.env
  docker compose --env-file "$OPENWA_ENV_FILE" \
    -f "$OPENWA_BASE_COMPOSE" -f "$OPENWA_ROUTE_COMPOSE" \
    -f "$OPENWA_HOST_COMPOSE" run --rm --no-deps openwa-bootstrap
'
```

If the existing backend is stopped, start that backend only after its mounted
credential is valid. Do not run a whole-stack deployment or migrations for a
messaging-storage incident. Require the real session `otp-readiness` to return
`ready:true` and the public API `/ready` to return `200` with OpenWA `up`.

While OpenWA is down the backend's circuit breaker (D160, see
`docs/deployment/OPENWA_OTP_MVP.md`) answers code requests «temporarily
unavailable» without spending the day's quota or ending anyone's code. The
backend asks OpenWA's `otp-readiness` itself every 30 seconds, with or
without code requests: a not-ready answer opens the breaker, and the first
ready answer at least `OPENWA_BREAKER_COOL_DOWN_MS` (default 30 s) after the
last not-ready one closes it. So it closes by itself within about a minute of
OpenWA answering ready; nothing needs restarting on the backend.
`checks.whatsappDelivery.breaker` in the operator's `/ready` shows it.

For an ordinary OpenWA restart with its mounts already verified, use:

```sh
sudo systemctl restart aarast-openwa.service
```

Container health alone does not prove a linked session or OTP delivery. A
real recipient delivery/verification test needs a separately authorized
recipient; no real message was sent by this recovery.

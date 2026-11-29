#!/bin/sh
# Runs as root on rk-server, from the folder openwa-host-sync.ps1 uploaded.
# Each step is one word, so the Windows side never quotes shell through ssh:
#
#   install    put the reviewed host files in place and reload systemd
#   storage    the encrypted-storage guard alone (is the volume open?)
#   missing    print each pinned OpenWA image Docker lacks
#   archive    write the root-only image archive from Docker's images
#   start      start OpenWA through both guards and wait until it is healthy
#   reconcile  the reviewed bootstrap: the same credential reconcile the
#              rotator runs every 6 hours, run once after a long outage
#   log        the service's last lines
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
# shellcheck disable=SC1091
. /etc/aarast/openwa-host.env
archive=/var/lib/aarast-openwa-images/openwa-images.tar
lib=/usr/local/lib/aarast

compose() {
  docker compose --env-file "$OPENWA_ENV_FILE" -f "$OPENWA_BASE_COMPOSE" \
    -f "$OPENWA_ROUTE_COMPOSE" -f "$OPENWA_HOST_COMPOSE" "$@"
}

guard() {
  python3 "$lib/openwa_image_guard.py" "$1" --env-file "$OPENWA_ENV_FILE" \
    --compose "$OPENWA_BASE_COMPOSE" --compose "$OPENWA_ROUTE_COMPOSE" \
    --compose "$OPENWA_HOST_COMPOSE" --archive "$archive"
}

case "${1:-}" in
  install)
    install -d -o root -g root -m 0755 "$lib"
    install -o root -g root -m 0644 "$here/openwa_storage_check.py" "$here/openwa_image_guard.py" "$lib/"
    install -o root -g root -m 0644 "$here/docker-compose.openwa.host.yml" /etc/aarast/openwa-host.compose.yml
    install -o root -g root -m 0644 "$here/aarast-openwa.service" /etc/systemd/system/aarast-openwa.service
    systemctl daemon-reload
    echo "PASS: host files installed"
    ;;
  storage)
    python3 "$lib/openwa_storage_check.py" --secure "$OPENWA_SECURE_ROOT" --mapper "$OPENWA_MAPPER" \
      --image "$OPENWA_STORAGE_IMAGE" --credential "$OPENWA_CREDENTIAL_BIND"
    ;;
  missing) guard missing ;;
  archive) guard save ;;
  start)
    systemctl reset-failed aarast-openwa.service 2>/dev/null || true
    systemctl restart aarast-openwa.service
    # Active is not enough: Compose can still fail after systemd starts it
    # (2026-11-29). Healthy is OpenWA's own readiness check passing.
    for _ in $(seq 1 36); do
      if [ "$(systemctl is-active aarast-openwa.service || true)" = failed ]; then
        echo "FAIL: aarast-openwa.service failed" >&2
        exit 1
      fi
      id=$(compose ps -q openwa 2>/dev/null || true)
      if [ -n "$id" ] && [ "$(docker inspect -f '{{.State.Health.Status}}' "$id" 2>/dev/null || true)" = healthy ]; then
        echo "PASS: OpenWA is running and healthy"
        exit 0
      fi
      sleep 5
    done
    echo "FAIL: OpenWA did not become healthy within 3 minutes" >&2
    exit 1
    ;;
  reconcile) compose run --rm --no-deps openwa-bootstrap ;;
  log) journalctl -u aarast-openwa.service -n 30 --no-pager -o cat ;;
  *)
    echo "usage: $0 install|storage|missing|archive|start|reconcile|log" >&2
    exit 2
    ;;
esac

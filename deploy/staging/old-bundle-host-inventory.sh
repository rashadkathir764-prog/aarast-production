#!/bin/sh
# RA-OP-02 (D162): read-only inventory of every container on this host, for
# old-bundle-check.ps1. Prints tab-separated rows:
#   C  name  compose-project  image  state  networks  network-mode  ports
#   E  name  SETTING  first 16 hex digits of the value's SHA-256
#   M  name  host source of a mount
# A setting value is never printed, and values under 16 characters are skipped.
# Nothing is started, stopped, changed or copied.
set -eu
command -v docker >/dev/null 2>&1 || { echo "docker is not on this host" >&2; exit 2; }
docker ps -aq --no-trunc | while IFS= read -r id; do
  [ -n "$id" ] || continue
  name=$(docker inspect -f '{{.Name}}' "$id")
  printf 'C\t%s\n' "$(docker inspect -f '{{.Name}}{{"\t"}}{{index .Config.Labels "com.docker.compose.project"}}{{"\t"}}{{.Config.Image}}{{"\t"}}{{.State.Status}}{{"\t"}}{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}{{"\t"}}{{.HostConfig.NetworkMode}}{{"\t"}}{{range $p, $b := .HostConfig.PortBindings}}{{$p}}={{range $b}}{{.HostIp}}:{{.HostPort}},{{end}};{{end}}' "$id")"
  docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$id" | while IFS= read -r line; do
    [ -n "$line" ] || continue
    key=${line%%=*}
    value=${line#*=}
    [ ${#value} -ge 16 ] || continue
    printf 'E\t%s\t%s\t%s\n' "$name" "$key" "$(printf '%s' "$value" | sha256sum | cut -c1-16)"
  done
  docker inspect -f '{{range .Mounts}}{{println .Source}}{{end}}' "$id" | while IFS= read -r source; do
    [ -n "$source" ] || continue
    printf 'M\t%s\t%s\n' "$name" "$source"
  done
done

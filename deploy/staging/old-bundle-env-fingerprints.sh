#!/bin/sh
# RA-OP-02 (D162): prints, for every setting in an env file whose value has
# 16 characters or more, its NAME and the first 16 hex digits of the value's
# SHA-256. A value is never printed. Read-only. old-bundle-check.ps1 runs it on
# the production host so its fingerprints can be compared with rk-server's.
set -eu
file=${1:-/opt/aarast/app/.env}
[ -r "$file" ] || { echo "cannot read $file" >&2; exit 2; }
tr -d '\r' <"$file" | grep -E '^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*=' | while IFS= read -r line; do
  line=${line#"${line%%[![:space:]]*}"}
  case $line in export[[:space:]]*) line=${line#export}; line=${line#"${line%%[![:space:]]*}"} ;; esac
  name=${line%%=*}
  value=${line#*=}
  case $value in
    \"*\") value=${value#\"}; value=${value%\"} ;;
    \'*\') value=${value#\'}; value=${value%\'} ;;
  esac
  [ ${#value} -ge 16 ] || continue
  printf 'P\t%s\t%s\n' "$name" "$(printf '%s' "$value" | sha256sum | cut -c1-16)"
done

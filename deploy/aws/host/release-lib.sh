#!/bin/bash
# Shared by deploy.sh and rollback.sh: one implementation of the steps a
# release start needs. Sourced, never run on its own.

env_file=/opt/aarast/app/.env
firebase_dir=/opt/aarast/firebase
release_lib_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Push notifications: the FCM service account lives in SSM as a SecureString.
# It is written root-made, backend-readable only (uid 1000, mode 0600) and is
# never printed. Without it the release stops: a backend started with push
# off records every push as DISABLED and no phone hears anything, which
# used to happen without a word. Starting without push on purpose takes
# AARAST_ALLOW_PUSH_DISABLED=1 (in the environment or the host env file).
# When the host env file names FIREBASE_EXPECTED_PROJECT_ID, a key of any
# other project stops the release too (the backend refuses it at boot).
release_push_env() {
  local region key_file allow expected
  region=$(sed -n 's/^AWS_REGION=//p' "$env_file")
  install -d -m 0755 "$firebase_dir"
  key_file=$firebase_dir/service-account.json
  if aws ssm get-parameter --region "$region" --name /aarast/firebase-service-account \
       --with-decryption --query Parameter.Value --output text >"$key_file.tmp" 2>/dev/null; then
    chown 1000:1000 "$key_file.tmp"
    chmod 0600 "$key_file.tmp"
    mv -f "$key_file.tmp" "$key_file"
    FIREBASE_PROJECT_ID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["project_id"])' "$key_file")
    expected=$(sed -n 's/^FIREBASE_EXPECTED_PROJECT_ID=//p' "$env_file")
    if [ -n "$expected" ] && [ "$FIREBASE_PROJECT_ID" != "$expected" ]; then
      echo "FAIL: the FCM key in SSM is for Firebase project $FIREBASE_PROJECT_ID, not $expected (FIREBASE_EXPECTED_PROJECT_ID); nothing was started" >&2
      return 1
    fi
    export PUSH_NOTIFICATIONS_ENABLED=true
    export FIREBASE_PROJECT_ID
    echo "push notifications enabled for $FIREBASE_PROJECT_ID"
  else
    rm -f "$key_file.tmp"
    allow=${AARAST_ALLOW_PUSH_DISABLED:-$(sed -n 's/^AARAST_ALLOW_PUSH_DISABLED=//p' "$env_file")}
    if [ "$allow" != "1" ]; then
      echo "FAIL: no FCM key could be read from SSM /aarast/firebase-service-account, so this release would start with push notifications off and no phone would hear anything. Put the key in SSM, or set AARAST_ALLOW_PUSH_DISABLED=1 to start without push on purpose; nothing was started" >&2
      return 1
    fi
    export PUSH_NOTIFICATIONS_ENABLED=false
    echo "push notifications disabled on purpose (AARAST_ALLOW_PUSH_DISABLED=1; no FCM key in SSM)"
  fi
}

# D139: the ways in beside the phone. Each is on when its settings are in
# SSM under /aarast/sign-in/ (SecureString, written from the operator's
# machine by deploy/aws/sign-in-settings.ps1) and hidden when none are:
#   Google  google-client-ids (the OAuth client IDs whose tokens it accepts)
#   email   email-smtp-url and email-from
#   Apple   apple-client-id, apple-team-id, apple-key-id, apple-private-key,
#           apple-token-key
# A way half set, or a value of the wrong shape, stops the release: it would
# otherwise offer a way in that fails. A parameter that cannot be read for
# another reason than its absence stops it too. Values are exported for
# compose's interpolation and never printed; the backend reads them at boot.
release_sign_in_env() {
  local region value name ways=phone
  local -A got=()
  region=$(sed -n 's/^AWS_REGION=//p' "$env_file")
  for name in google-client-ids email-smtp-url email-from apple-client-id \
              apple-team-id apple-key-id apple-private-key apple-token-key; do
    value=$(_release_sign_in_param "$region" "$name") || return 1
    [ -z "$value" ] || got[$name]=$value
  done

  if [ -n "${got[google-client-ids]:-}" ]; then
    value=${got[google-client-ids]//[[:space:]]/}
    if ! [[ $value =~ ^[0-9]+-[A-Za-z0-9_]+\.apps\.googleusercontent\.com(,[0-9]+-[A-Za-z0-9_]+\.apps\.googleusercontent\.com)*$ ]]; then
      echo "FAIL: SSM /aarast/sign-in/google-client-ids is not a comma-separated list of OAuth client IDs (…apps.googleusercontent.com); nothing was started" >&2
      return 1
    fi
    export AUTH_GOOGLE_CLIENT_IDS=$value
    ways+=", google"
  fi

  if [ -n "${got[email-smtp-url]:-}${got[email-from]:-}" ]; then
    if [ -z "${got[email-smtp-url]:-}" ] || [ -z "${got[email-from]:-}" ]; then
      echo "FAIL: the email sign-in is half set in SSM: it needs both /aarast/sign-in/email-smtp-url and /aarast/sign-in/email-from; nothing was started" >&2
      return 1
    fi
    if ! [[ ${got[email-smtp-url]} =~ ^smtps?:// ]] || ! [[ ${got[email-from]} == *@* ]]; then
      echo "FAIL: /aarast/sign-in/email-smtp-url must start with smtps:// (or smtp://) and /aarast/sign-in/email-from must hold an address; nothing was started" >&2
      return 1
    fi
    export AUTH_EMAIL_SMTP_URL=${got[email-smtp-url]} AUTH_EMAIL_FROM=${got[email-from]}
    ways+=", email"
  fi

  local apple=0
  for name in apple-client-id apple-team-id apple-key-id apple-private-key apple-token-key; do
    [ -z "${got[$name]:-}" ] || apple=$((apple + 1))
  done
  if [ "$apple" -gt 0 ]; then
    if [ "$apple" -lt 5 ]; then
      echo "FAIL: Apple sign-in is half set in SSM ($apple of its 5 settings under /aarast/sign-in/apple-*); nothing was started" >&2
      return 1
    fi
    # The key's lines travel as \n: the backend reads a PEM either way, and
    # an environment value keeps no line break through compose.
    export AUTH_APPLE_CLIENT_ID=${got[apple-client-id]} AUTH_APPLE_TEAM_ID=${got[apple-team-id]} \
      AUTH_APPLE_KEY_ID=${got[apple-key-id]} AUTH_APPLE_TOKEN_KEY=${got[apple-token-key]} \
      AUTH_APPLE_PRIVATE_KEY=${got[apple-private-key]//$'\n'/\\n}
    ways+=", apple"
  fi
  echo "sign-in ways: $ways"
}

# One /aarast/sign-in/ parameter on stdout, or nothing when it is absent.
_release_sign_in_param() {
  local region=$1 name=$2 err value
  err=$(mktemp)
  if value=$(aws ssm get-parameter --region "$region" --name "/aarast/sign-in/$name" \
       --with-decryption --query Parameter.Value --output text 2>"$err"); then
    rm -f "$err"
    printf '%s' "$value"
    return 0
  fi
  if grep -q ParameterNotFound "$err"; then
    rm -f "$err"
    return 0
  fi
  echo "FAIL: SSM /aarast/sign-in/$name could not be read ($(tr -d '\n' <"$err" | head -c 200)); nothing was started" >&2
  rm -f "$err"
  return 1
}

# RA-OP-25: the host builds no image. CI builds and scans them once and records
# each one's content digest (its image id) in release-images.json; this loads
# the tar of each and keeps it only if it is exactly the image CI named, under
# the tag compose reads. Anything else is removed and the release stops before
# it touches the running one.
release_load_images() {
  local dir=$1 release=$2 name file want got required lines
  required="aarast-backend aarast-admin-web aarast-public-site aarast-openwa-link"
  lines=$(python3 - "$dir/release-images.json" "$release" $required <<'PY'
import json, re, sys
manifest = json.load(open(sys.argv[1]))
release, required = sys.argv[2], sys.argv[3:]
if manifest.get("release") != release:
    raise SystemExit("FAIL: the manifest is for release %s, not %s" % (manifest.get("release"), release))
images = {image.get("name"): image for image in manifest.get("images", [])}
for name in required:
    image = images.get(name)
    if image is None:
        raise SystemExit("FAIL: %s is missing from the manifest" % name)
    if not re.fullmatch(r"[A-Za-z0-9._-]+\.tar", image.get("file", "")):
        raise SystemExit("FAIL: the file of %s is not a file name" % name)
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", image.get("id", "")):
        raise SystemExit("FAIL: %s has no content digest in the manifest" % name)
    print(name, image["file"], image["id"])
PY
  ) || return 1
  while read -r name file want; do
    [ -s "$dir/$file" ] || { echo "FAIL: the file of $name is missing ($file)" >&2; return 1; }
    docker load -i "$dir/$file" >/dev/null
    got=$(docker image inspect --format '{{.Id}}' "$name:$release" 2>/dev/null || true)
    if [ "$got" != "$want" ]; then
      echo "FAIL: $name:$release is not the image CI built (wanted $want, got ${got:-nothing})" >&2
      docker image rm "$name:$release" >/dev/null 2>&1 || true
      return 1
    fi
    echo "loaded $name:$release ($want)"
  done <<<"$lines"
}

# RA-BE-146: rolling back puts older code on the database the newer release
# already migrated. That is safe only when every migration the older release
# does not know leaves what it reads and writes alone. Migrations are not only
# additions (columns and tables are dropped, enum values added, columns made
# NOT NULL), so this names the ones the target does not know, reads their SQL
# from the image that ran them, and refuses when any takes something away.
# Usage: release_rollback_check <current-image> <target-image> <applied-names>
release_rollback_check() {
  local current=$1 target=$2 applied=$3 known unknown name count tmp reasons
  local -a files=()
  known=$(docker run --rm --entrypoint ls "$target" prisma/migrations) \
    || { echo "FAIL: the migrations of $target cannot be listed" >&2; return 1; }
  unknown=$(printf '%s\n' "$applied" | sort | grep -v '^$' | grep -vxF -f <(printf '%s\n' "$known") || true)
  if [ -z "$unknown" ]; then
    echo "no migration the target release does not know: the rollback is code only"
    return 0
  fi
  count=$(printf '%s\n' "$unknown" | wc -l)
  echo "$count migrations the target release does not know: $(printf '%s ' $unknown | sed 's/ $//')"
  tmp=$(mktemp -d)
  for name in $unknown; do
    if ! docker run --rm --entrypoint cat "$current" "prisma/migrations/$name/migration.sql" >"$tmp/$name.sql" 2>/dev/null \
       || [ ! -s "$tmp/$name.sql" ]; then
      echo "FAIL: $name cannot be read from $current, so the rollback is not guessed at" >&2
      rm -rf "$tmp"
      return 1
    fi
    files+=("$name=$tmp/$name.sql")
  done
  if reasons=$(python3 "$release_lib_dir/migration-breaks-older-code.py" "${files[@]}"); then
    rm -rf "$tmp"
    echo "all of them only add (new tables, nullable or defaulted columns, indexes): the older code runs on the database as it is"
    return 0
  fi
  rm -rf "$tmp"
  {
    echo "FAIL: this rollback is refused. The database has changes the older release breaks on:"
    printf '  %s\n' "$reasons"
    echo "Roll forward with a fix on top of the newer release. restore.sh is not a way back for code (it is for corrupted data only, and the data written since the deploy is exported first: docs/handover/OPERATIONS.md)."
  } >&2
  return 1
}

# docker compose against the host env file, from the release's deploy/aws.
dc() { docker compose --env-file "$env_file" "$@"; }

# The release /opt/aarast/current points at, or nothing on a first deploy.
release_current() {
  # `readlink -f` answers even for a missing link, so the link is checked first.
  if [ -L /opt/aarast/current ]; then basename "$(readlink -f /opt/aarast/current)"; fi
}

# A dump of the live database before anything changes it (RA-OP-05). Run from
# a release's deploy/aws. Kept five on the host and copied to the ops bucket.
release_backup_before() {
  local reason=$1 ops_bucket=$2 db owner stamp dir dump
  if [ -z "$(dc ps -q postgres 2>/dev/null)" ]; then
    echo "no running database yet: nothing to back up"
    return 0
  fi
  db=$(sed -n 's/^POSTGRES_DB=//p' "$env_file")
  owner=$(sed -n 's/^POSTGRES_OWNER_USER=//p' "$env_file")
  stamp=$(date -u +%Y%m%dT%H%M%SZ)
  dir=/opt/aarast/backups/pre-deploy
  install -d -m 0700 "$dir"
  dump="$dir/$stamp-$reason.dump"
  dc exec -T postgres pg_dump -U "$owner" -d "$db" --format=custom >"$dump.tmp"
  [ -s "$dump.tmp" ] || { rm -f "$dump.tmp"; echo "FAIL: the pre-deploy dump is empty" >&2; return 1; }
  mv -f "$dump.tmp" "$dump"
  aws s3 cp "$dump" "s3://$ops_bucket/backups/pre-deploy/$(basename "$dump")" --only-show-errors
  echo "pre-deploy backup: $(basename "$dump") ($(stat -c %s "$dump") bytes, copied to the ops bucket)"
  ls -1t "$dir"/*.dump 2>/dev/null | tail -n +6 | xargs -r rm -f
}

# Waits up to about four minutes for the backend health check.
release_wait_healthy() {
  local state=starting
  echo "waiting for the backend to become healthy"
  for _ in $(seq 1 40); do
    state=$(docker inspect --format '{{.State.Health.Status}}' "$(dc ps -q backend)" 2>/dev/null || echo starting)
    [ "$state" = healthy ] && break
    sleep 6
  done
  dc ps --format 'table {{.Service}}\t{{.Status}}'
  if [ "$state" != healthy ]; then
    dc logs --tail 60 backend
    return 1
  fi
}

# NEW-513 (D143): keeps the releases it is told to keep, by name, and removes
# the tree and the images of every other release folder. Never by age: the
# temporary <sha>-images folder deploy.sh makes is newer than every tree and
# used to take the previous release's place. Those folders belong to deploy.sh's
# EXIT trap and are left alone. deploy.sh calls this only after the new release
# is healthy; with nothing to keep it deletes nothing.
# Usage: release_prune_releases <releases-dir> <keep-sha>... (empty ones are skipped)
release_prune_releases() {
  local dir=$1 sha keep=0 entry name
  shift
  for sha in "$@"; do
    [ -z "$sha" ] || keep=$((keep + 1))
  done
  [ "$keep" -gt 0 ] || { echo "FAIL: no release to keep was named, so nothing is pruned" >&2; return 1; }
  for entry in "$dir"/*/; do
    [ -d "$entry" ] || continue
    name=$(basename "$entry")
    case "$name" in *-images) continue ;; esac
    for sha in "$@"; do
      [ "$sha" != "$name" ] || continue 2
    done
    rm -rf "${dir:?}/$name"
    docker image rm "aarast-backend:$name" "aarast-admin-web:$name" \
      "aarast-public-site:$name" "aarast-openwa-link:$name" >/dev/null 2>&1 || true
    echo "pruned release $name"
  done
}

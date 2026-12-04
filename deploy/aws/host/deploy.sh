#!/bin/bash
# Starts one release on the host. The release tree (git archive of deploy) is
# already extracted in /opt/aarast/releases/<sha>, and the images CI built for
# it are in the ops bucket under releases/<sha>/images (RA-OP-25).
# Usage: deploy.sh <release-sha> <ops-bucket>
set -euo pipefail
release=${1:?release sha}
ops_bucket=${2:?ops bucket}
tree=/opt/aarast/releases/$release
# shellcheck source=release-lib.sh
. "$tree/deploy/aws/host/release-lib.sh"
[ -f "$env_file" ] || { echo "FAIL: run prepare-env.sh first" >&2; exit 1; }

# RA-OP-25: the images are the ones CI built and scanned for this commit
# (release.ps1 put them in the ops bucket with their content digests); the
# host builds nothing, and a copy that is not exactly the recorded image stops
# the release here, before anything running is touched.
images_dir=/opt/aarast/releases/$release-images
rm -rf "$images_dir"
trap 'rm -rf "$images_dir"' EXIT
install -d -m 0700 "$images_dir"
aws s3 cp --recursive "s3://$ops_bucket/releases/$release/images" "$images_dir" --only-show-errors
release_load_images "$images_dir" "$release"
echo "images loaded for $release"

release_push_env
release_sign_in_env

cd "$tree/deploy/aws"
export AARAST_RELEASE=$release
# The migrations of the new release run inside `up` and only go forward, so
# the database is dumped first; and the release that was live is recorded so
# rollback.sh can put it back (RA-OP-05).
previous=$(release_current)
release_backup_before "before-$release" "$ops_bucket"
if [ -n "$previous" ] && [ "$previous" != "$release" ]; then
  echo "$previous" >/opt/aarast/previous-release
fi
dc up -d --remove-orphans --quiet-pull
ln -sfn "$tree" /opt/aarast/current

# Nightly copy of the database dumps to S3 (kept 30 days by the bucket rule).
cat >/etc/cron.d/aarast-backup-sync <<EOF
30 3 * * * root aws s3 sync /var/lib/docker/volumes/aarast_postgres_backups/_data s3://$ops_bucket/backups/ --only-show-errors
EOF
chmod 0644 /etc/cron.d/aarast-backup-sync

# RA-BE-147: the WAL Postgres archives goes to the bucket every five minutes,
# and a base backup every Sunday at 01:10 UTC; together they are a point in
# time (host/pitr-restore.sh).
cat >/etc/cron.d/aarast-wal-sync <<CRON
*/5 * * * * root bash /opt/aarast/current/deploy/aws/host/wal-sync.sh $ops_bucket
CRON
chmod 0644 /etc/cron.d/aarast-wal-sync
cat >/etc/cron.d/aarast-base-backup <<CRON
10 1 * * 0 root bash /opt/aarast/current/deploy/aws/host/base-backup.sh $ops_bucket
CRON
chmod 0644 /etc/cron.d/aarast-base-backup

if ! release_wait_healthy; then
  echo "FAIL: release $release is not healthy; rollback.sh puts back ${previous:-the previous release}. Nothing was deleted." >&2
  exit 1
fi

# Only a healthy release prunes (D143): a failed one deletes nothing, so what
# rollback.sh needs is still there. Kept by name, never by age: the new release
# and the one rollback.sh reads from /opt/aarast/previous-release (the live one
# before this deploy, or the earlier one when the same release is redeployed).
keep_previous=$(cat /opt/aarast/previous-release 2>/dev/null || true)
release_prune_releases /opt/aarast/releases "$release" "$keep_previous"
docker builder prune -f --filter until=72h >/dev/null 2>&1 || true
echo "PASS: release $release is live"

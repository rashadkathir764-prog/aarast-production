#!/bin/bash
# Builds a fake /opt/aarast/releases in the scratch folder, gives each folder the mtime the real
# sequence would give it, then runs deploy.sh's cleanup lines alone.
set -eu
S=$(cd "$(dirname "$0")" && pwd)
PREV=7f05dd2d6aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa   # fake sha of the release before a3e6fe82d
OLD=a3e6fe82da7f20f54b38192b12210c52e412132f
NEW=05b3ca83c971e92d7b63d78769df9ad6a2433d62
mk_tree() { mkdir -p "$1/deploy/aws/host"; : > "$1/deploy/aws/host/deploy.sh"; touch -d "$2" "$1"; }
mk_images() { mkdir -p "$1";   # install -d -m 0700 in deploy.sh:21 (mode cannot be set on Windows)
  : > "$1/release-images.json"; : > "$1/aarast-backend.tar"; touch -d "$2" "$1"; }
show() { echo "  ls -1dt (newest first):"; ls -1dt --full-time "$R"/*/ | awk -v r="$R/" '{sub(r,"",$NF); print "    "$NF"  "$6" "substr($7,1,8)}'; }

echo "=== Case A: a normal deploy of main after a3e6fe82d (release.ps1 extracts the tree, then deploy.sh makes <sha>-images)"
R=$S/A/releases; mkdir -p "$R"
mk_tree "$R/$PREV" '2026-11-25 10:00:00'      # tree of an older release, if any is left
mk_tree "$R/$OLD"  '2026-11-29 11:40:00'      # live release, extracted by its release.ps1
mk_tree "$R/$NEW"  '2026-11-30 20:00:00'      # release.ps1:84-86, just before deploy.sh
mk_images "$R/$NEW-images" '2026-11-30 20:01:30'  # deploy.sh:21-22, still there at :62 (trap runs at EXIT, :20)
show
echo "  cleanup output:"; bash "$S/cleanup.sh" "$R" | sed 's/^/    /'
echo "  left after cleanup:"; ls -1d "$R"/*/ | sed "s#$R/#    #"
echo "  after the EXIT trap (rm -rf <new>-images):"; rm -rf "$R/$NEW-images"; ls -1d "$R"/*/ | sed "s#$R/#    #"
echo "  rollback.sh:27 test for target $OLD:"; [ -d "$R/$OLD/deploy/aws" ] && echo "    tree present" || echo "    FAIL: the tree of $OLD is gone"

echo
echo "=== Case B: README step 4a WITH touch (failed main deploy; trees of main and a3e6fe82d left; deploy.sh a3e6fe82d)"
R=$S/B/releases; mkdir -p "$R"
mk_tree "$R/$OLD" '2026-11-29 11:40:00'
mk_tree "$R/$NEW" '2026-11-30 20:00:00'
touch -d '2026-11-30 20:30:00' "$R/$OLD"           # README step 4a: touch /opt/aarast/releases/$old
mk_images "$R/$OLD-images" '2026-11-30 20:31:00'
show
echo "  cleanup output:"; bash "$S/cleanup.sh" "$R" | sed 's/^/    /'
rm -rf "$R/$OLD-images"; echo "  left:"; ls -1d "$R"/*/ | sed "s#$R/#    #"

echo
echo "=== Case C: the same step 4a WITHOUT touch"
R=$S/C/releases; mkdir -p "$R"
mk_tree "$R/$OLD" '2026-11-29 11:40:00'
mk_tree "$R/$NEW" '2026-11-30 20:00:00'
mk_images "$R/$OLD-images" '2026-11-30 20:31:00'
show
echo "  cleanup output:"; bash "$S/cleanup.sh" "$R" | sed 's/^/    /'
rm -rf "$R/$OLD-images"; echo "  left:"; ls -1d "$R"/*/ 2>/dev/null | sed "s#$R/#    #"; echo "    (current -> $OLD after deploy.sh:40)"

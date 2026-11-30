#!/bin/bash
# The logic of release_rollback_check (deploy/aws/host/release-lib.sh, the
# same blob at a3e6fe82d and 05b3ca83c) for a rollback 05b3ca83c -> a3e6fe82d,
# with the two `docker run` reads replaced by git reads of the same trees:
#   known   = `ls prisma/migrations` of the target image  -> git ls-tree a3e6fe82d
#   <name>.sql from the current image                     -> git show 05b3ca83c
#   applied = read from the rehearsal database itself, with rollback.sh's query.
# Usage: rollback-check.sh <applied-names-file>
# Next to it: migration-breaks-older-code.py (git show 05b3ca83c:deploy/aws/host/...)
# and known-a3e6fe82d.txt (git ls-tree --name-only a3e6fe82d backend/prisma/migrations/).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
applied=$(cat "$1")
known=$(cat "$here/known-a3e6fe82d.txt")
unknown=$(printf '%s\n' "$applied" | sort | grep -v '^$' | grep -vxF -f <(printf '%s\n' "$known") || true)
if [ -z "$unknown" ]; then
  echo "no migration the target release does not know: the rollback is code only"
  exit 0
fi
count=$(printf '%s\n' "$unknown" | wc -l)
echo "$count migrations the target release does not know: $(printf '%s ' $unknown | sed 's/ $//')"
tmp=$(mktemp -d)
files=()
for name in $unknown; do
  git -C /d/projects/aarast show "05b3ca83c:backend/prisma/migrations/$name/migration.sql" >"$tmp/$name.sql"
  files+=("$name=$tmp/$name.sql")
done
set +e
reasons=$(python -I "$here/migration-breaks-older-code.py" "${files[@]}")
code=$?
set -e
rm -rf "$tmp"
echo "migration-breaks-older-code.py exit=$code"
[ -n "$reasons" ] && printf 'reasons:\n%s\n' "$reasons"
if [ "$code" -eq 0 ]; then
  echo "all of them only add (new tables, nullable or defaulted columns, indexes): the older code runs on the database as it is"
else
  echo "FAIL: this rollback is refused."
fi
exit "$code"

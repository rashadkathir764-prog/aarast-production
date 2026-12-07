#!/bin/bash
# deploy.sh:62-67 verbatim, with /opt/aarast/releases -> $R and docker replaced by echo (no docker here).
R=$1
ls -1dt $R/*/ | tail -n +3 | while read -r old; do
  old_sha=$(basename "$old")
  rm -rf "$old"
  echo "docker image rm aarast-backend:$old_sha aarast-admin-web:$old_sha aarast-public-site:$old_sha aarast-openwa-link:$old_sha"
done

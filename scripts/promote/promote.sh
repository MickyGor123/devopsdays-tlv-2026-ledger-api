#!/usr/bin/env bash
# Create (once) the application version from the build, then promote it to a stage (or release it to PROD).
# Usage: promote.sh <DEV|STAGING|PROD> <version> <build-number>
set -euo pipefail
STAGE="${1:?}"; VER="${2:?}"; BN="${3:?}"
source "$(dirname "$0")/../lib/common.sh"
lab_names   # APP_KEY, BUILD_NAME from PROJECT_KEY
# Create the version once; later stages find it already there (HTTP 409) and just promote it.
OUT=$(jf apptrust version-create "$APP_KEY" "$VER" --source-type-builds="name=${BUILD_NAME}, id=${BN}, repo-key=${PROJECT_KEY}-build-info" 2>&1) \
  || { grep -q "already exists" <<<"$OUT" || { echo "$OUT" >&2; exit 1; }; echo "[promote] version ${VER} already exists"; }
if [ "$STAGE" = "PROD" ]; then   # PROD is the release stage
  jf apptrust version-release "$APP_KEY" "$VER"
else
  jf apptrust version-promote "$APP_KEY" "$VER" "$STAGE"
fi
echo "[promote] ${APP_KEY} ${VER} -> ${STAGE}"

#!/usr/bin/env bash
# Xray scan of the build -> predicate {tool, critical, high, medium, low, total}
# Usage: security-scan.sh <out.json>   (needs JFROG_CLI_BUILD_NAME/NUMBER/PROJECT in env)
set -euo pipefail
OUT="${1:?out.json}"
mkdir -p "$(dirname "$OUT")"
# Xray only scans builds it has been told to index. Idempotent; needs the build to be published already.
jf xr curl -X POST "/api/v1/binMgr/builds?projectKey=${JFROG_CLI_BUILD_PROJECT}" \
  -H 'Content-Type: application/json' -d "{\"names\":[\"${JFROG_CLI_BUILD_NAME}\"]}" >/dev/null 2>&1 || true
sleep 5
RAW=$(jf build-scan "${JFROG_CLI_BUILD_NAME}" "${JFROG_CLI_BUILD_NUMBER}" --project "${JFROG_CLI_BUILD_PROJECT}" --fail=false --format json 2>/dev/null | sed -n '/^[\[{]/,$p' || true)
# Fail closed: no scan result is NOT "zero findings".
[ -n "$RAW" ] || { echo "[security-scan] Xray returned no result" >&2; exit 1; }
echo "$RAW" | jq '
  [ .. | objects | select(has("severity")) | .severity | ascii_downcase ] as $s
  | {tool:"jfrog-xray",
     critical: ($s|map(select(.=="critical"))|length),
     high:     ($s|map(select(.=="high"))|length),
     medium:   ($s|map(select(.=="medium"))|length),
     low:      ($s|map(select(.=="low"))|length),
     total:    ($s|length)}' > "$OUT"
cat "$OUT"

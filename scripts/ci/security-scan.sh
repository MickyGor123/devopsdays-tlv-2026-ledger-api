#!/usr/bin/env bash
# Xray scan of the build -> predicate {tool, critical, high, medium, low, total}
# Usage: security-scan.sh <out.json>   (needs JFROG_CLI_BUILD_NAME/NUMBER/PROJECT in env)
set -euo pipefail
OUT="${1:?out.json}"
mkdir -p "$(dirname "$OUT")"
# The platform admin indexed this build name for Xray when your project was provisioned (indexing needs admin rights).
# Xray needs a moment to ingest a freshly published build: retry before giving up.
RAW=""
for _ in 1 2 3 4 5 6; do
  RAW=$(jf build-scan "${JFROG_CLI_BUILD_NAME}" "${JFROG_CLI_BUILD_NUMBER}" --project "${JFROG_CLI_BUILD_PROJECT}" --fail=false --format json 2>/dev/null | sed -n '/^[\[{]/,$p' || true)
  [ -n "$RAW" ] && break
  sleep 10
done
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

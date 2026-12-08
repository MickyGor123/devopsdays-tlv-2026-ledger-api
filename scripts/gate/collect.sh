#!/usr/bin/env bash
# Collect everything the policy needs into one JSON document (the gate's INPUT).
# Usage: collect.sh <image-manifest-path> <target-stage> <out.json>
# The evidence is fetched FROM THE PLATFORM and signature-verified there - the CI job's own claims are not trusted.
set -euo pipefail
MANIFEST="${1:?manifest path}"; STAGE="${2:?stage}"; OUT="${3:?out}"
mkdir -p "$(dirname "$OUT")"
: "${PROJECT_KEY:?}"
EV=$(jf evd get --subject-repo-path "$MANIFEST" --project "$PROJECT_KEY" --include-predicate --format json 2>/dev/null | sed -n '/^{/,$p')
echo "$EV" | jq --arg stage "$STAGE" --arg manifest "$MANIFEST" --arg tree "${TREE:-}" '
  { stage: $stage, manifest: $manifest, expected_tree: $tree,
    evidence: [ (.result.evidence // [])[]
      | { kind: (.predicateType | capture("evidence/(?<k>[a-z-]+)/v1").k),
          verified: .verified, signer: .signingKey.alias, predicate: .predicate } ] }' > "$OUT"
echo "[gate] collected $(jq '.evidence|length' "$OUT") evidence record(s) for $STAGE"

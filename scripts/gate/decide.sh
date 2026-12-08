#!/usr/bin/env bash
# Evaluate policy/gate.rego against the collected input. Exit 0 = allow, 1 = deny (reasons printed).
# Usage: decide.sh <input.json>
set -euo pipefail
IN="${1:?input.json}"; DIR="$(cd "$(dirname "$0")/../.." && pwd)"
RES=$(opa eval -f json -d "$DIR/policy/gate.rego" -i "$IN" 'data.lab.gate')
ALLOW=$(echo "$RES" | jq -r '.result[0].expressions[0].value.allow')
echo "$RES" | jq -r '.result[0].expressions[0].value.deny[]? | "  DENY: \(.)"'
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Gate decision for $(jq -r .stage "$IN"): **$([ "$ALLOW" = true ] && echo ALLOW || echo DENY)**"
    echo ""; echo "| evidence | verified |"; echo "|---|---|"
    jq -r '.evidence[] | "| \(.kind) | \(.verified) |"' "$IN"
    echo ""; echo "$RES" | jq -r '.result[0].expressions[0].value.deny[]? | "- DENY: \(.)"'
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$ALLOW" = "true" ]; then echo "[gate] ALLOW"; else echo "[gate] DENY"; exit 1; fi

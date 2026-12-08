#!/usr/bin/env bash
# Release approval predicate. Usage: approval-predicate.sh <out.json>   (env: APPROVER, TICKET, TREE)
set -euo pipefail
mkdir -p "$(dirname "${1:?out}")"
jq -n --arg approver "${APPROVER:?}" --arg ticket "${TICKET:-none}" --arg tree "${TREE:?}" \
  --arg run "${GITHUB_RUN_ID:-local}" --arg at "$(date -u +%FT%TZ)" \
  '{approver:$approver, ticket:$ticket, tree:$tree, approvedAt:$at, workflowRun:$run}' > "${1:?out}"

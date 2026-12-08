#!/usr/bin/env bash
# Compute the build's unique identity from the SIGNED commit and write the build-identity predicate.
#
#   build-id = sha256( tree hash : commit sha : signer key fingerprint )
#
# The trust root (allowed_signers) is read from the BASE branch, never from the pull request itself,
# so a PR cannot add its own key to the list. An unsigned or untrusted commit does not fail the build:
# it is recorded as signatureVerified=false, and the promotion gate refuses to move it forward.
#
# Usage: build-identity.sh <out-predicate.json>
source "$(dirname "$0")/../lib/common.sh"
OUT="${1:?usage: build-identity.sh <out-predicate.json>}"

COMMIT="$(git rev-parse HEAD)"
TREE="$(tree_hash)"
BASE_REF="${GITHUB_BASE_REF:-${BASE_REF:-dev}}"
ALLOWED="${RUNNER_TEMP:-/tmp}/allowed_signers"

VERIFIED=false; PRINCIPAL=""; FINGERPRINT=""
if git fetch --quiet --depth=1 origin "$BASE_REF" 2>/dev/null && git show FETCH_HEAD:.trust/allowed_signers > "$ALLOWED" 2>/dev/null; then
  if RESULT="$(git -c gpg.format=ssh -c gpg.ssh.allowedSignersFile="$ALLOWED" verify-commit HEAD 2>&1)"; then
    VERIFIED=true
    PRINCIPAL="$(echo "$RESULT" | sed -n 's/.*Good "git" signature for \(.*\) with .* key .*/\1/p' | head -1)"
    FINGERPRINT="$(echo "$RESULT" | sed -n 's/.*key \(SHA256:[^ ]*\).*/\1/p' | head -1)"
  else
    log "commit signature NOT verified: ${RESULT}"
  fi
else
  log "no .trust/allowed_signers on ${BASE_REF}: the commit cannot be verified"
fi

BUILD_ID="$(printf '%s:%s:%s' "$TREE" "$COMMIT" "$FINGERPRINT" | shasum -a 256 | cut -d' ' -f1)"

mkdir -p "$(dirname "$OUT")"
jq -n \
  --arg buildId "$BUILD_ID" --arg tree "$TREE" --arg commit "$COMMIT" \
  --argjson verified "$VERIFIED" --arg principal "$PRINCIPAL" --arg fingerprint "$FINGERPRINT" \
  --arg repository "${GITHUB_REPOSITORY:-local}" --arg ref "${GITHUB_HEAD_REF:-${GITHUB_REF_NAME:-local}}" \
  --arg run "${GITHUB_RUN_ID:-0}" --arg runNumber "${GITHUB_RUN_NUMBER:-0}" --arg actor "${GITHUB_ACTOR:-local}" \
  '{buildId:$buildId, tree:$tree, commit:$commit, signatureVerified:$verified, signerPrincipal:$principal,
    signerFingerprint:$fingerprint, repository:$repository, ref:$ref, workflowRun:$run, runNumber:$runNumber, actor:$actor}' > "$OUT"

set_output build-id "$BUILD_ID"
set_output signature-verified "$VERIFIED"

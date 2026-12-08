#!/usr/bin/env bash
# Sign a predicate and attach it as evidence in Artifactory.
#
#   attest.sh image <repo/path/to/manifest.json> <kind> <predicate.json>
#   attest.sh app   <application-key> <application-version> <kind> <predicate.json>
#
# <kind> is one of the lab's evidence kinds (build-identity, unit-test, security-scan, ...); the predicate
# type URI is derived from it. Needs JFROG_CLI_SIGNING_KEY (private key) and EVIDENCE_KEY_ALIAS.
source "$(dirname "$0")/../lib/common.sh"
need JFROG_CLI_SIGNING_KEY EVIDENCE_KEY_ALIAS

case "${1:-}" in
  image)
    SUBJECT=(--subject-repo-path "${2:?image path}" --project "${PROJECT_KEY:?PROJECT_KEY}")
    KIND="${3:?kind}"; PREDICATE="${4:?predicate file}" ;;
  app)
    # The project is derived from the application, so --project is not allowed here.
    SUBJECT=(--application-key "${2:?application key}" --application-version "${3:?application version}")
    KIND="${4:?kind}"; PREDICATE="${5:?predicate file}" ;;
  *) die "usage: attest.sh image|app ..." ;;
esac

log "attesting ${KIND} on ${SUBJECT[*]}"
jf evd create "${SUBJECT[@]}" \
  --predicate "$PREDICATE" --predicate-type "$(ptype "$KIND")" \
  --key-alias "$EVIDENCE_KEY_ALIAS"

# Make the attestation visible in the pipeline run (the Summary tab of the GitHub Actions run).
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  { echo "#### Attestation: \`${KIND}\`"; echo "signed with key alias \`${EVIDENCE_KEY_ALIAS}\`"; echo '```json'; jq . "$PREDICATE"; echo '```'; } >> "$GITHUB_STEP_SUMMARY"
fi

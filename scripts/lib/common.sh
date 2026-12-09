#!/usr/bin/env bash
# Shared helpers for the lab's CI/CD scripts. Source this file; it does not run anything.
# Environment: PROJECT_KEY must be set (workflow-level `env:` block, value ${{ vars.PROJECT_KEY }}); every script calls lab_names.
set -euo pipefail

EVIDENCE_BASE="https://nimbuspay.dev/evidence"

log()  { echo "[lab] $*" >&2; }
die()  { echo "[lab][error] $*" >&2; exit 1; }
need() {
  local v
  for v in "$@"; do
    [ -n "${!v:-}" ] || die "missing environment variable: $v - set it in the workflow-level or job-level 'env:' block (repo variables are read as \${{ vars.$v }})"
  done
}

# Predicate type URI for one of the lab's evidence kinds, e.g. $(ptype build-identity)
ptype() { echo "${EVIDENCE_BASE}/$1/v1"; }

# git's own content hash of the WHOLE repository: identical content => identical tree, whatever the history.
tree_hash() { git rev-parse 'HEAD^{tree}'; }

# Print key=value, and also append it to $GITHUB_OUTPUT when running inside GitHub Actions.
set_output() {
  echo "$1=$2"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1=$2" >> "$GITHUB_OUTPUT"; fi
}

# Conventional names derived from PROJECT_KEY, so every script agrees about them.
# shellcheck disable=SC2034  # variables are consumed by the scripts that source this file
lab_names() {
  need PROJECT_KEY
  IMAGE_NAME="${IMAGE_NAME:-ledger-api}"
  DOCKER_DEV_LOCAL="${PROJECT_KEY}-docker-dev-local"
  DOCKER_STAGING_LOCAL="${PROJECT_KEY}-docker-staging-local"
  DOCKER_PROD_LOCAL="${PROJECT_KEY}-docker-prod-local"
  NPM_VIRTUAL="${PROJECT_KEY}-npm"
  DOCKER_VIRTUAL="${PROJECT_KEY}-docker"
  BUILD_NAME="${PROJECT_KEY}-${IMAGE_NAME}"
  APP_KEY="${APP_KEY:-${PROJECT_KEY}-${IMAGE_NAME}}"
}

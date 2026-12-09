#!/usr/bin/env bash
# Ask the platform: has this exact repository content already been built?
# The question is keyed on the repository TREE hash, not the commit id: a merge is a new commit over
# identical content, which is exactly why commit-keyed caches never hit and teams rebuild for nothing.
#
# Needs: PROJECT_KEY in the env, JFrog CLI configured. Run it with `bash scripts/ci/identity.sh` in a step WITH an `id:` (the outputs go to GITHUB_OUTPUT).
# Prints (and exports to GITHUB_OUTPUT): tree, built, tag, image-path, build-name, build-number
source "$(dirname "$0")/../lib/common.sh"
lab_names

TREE="$(tree_hash)"
set_output tree "$TREE"

# Probe the MANIFEST, not the repository: image layers are deduplicated across images.
HIT="$(jf rt search "${DOCKER_DEV_LOCAL}/${IMAGE_NAME}/*/manifest.json" \
        --props "lab.source.tree=${TREE}" --limit 1 || echo '[]')"

if [ "$(echo "$HIT" | jq 'length')" -eq 0 ]; then
  log "tree ${TREE} is new to the platform"
  set_output built false
  exit 0
fi

PATH_IN_REPO="$(echo "$HIT" | jq -r '.[0].path')"
set_output built true
set_output image-path "${PATH_IN_REPO}"   # `jf rt search` paths already start with the repo key
set_output tag "$(echo "$HIT" | jq -r '.[0].path | split("/") | .[-2]')"
# build.name / build.number are set by `jf rt build-publish` on the image's artifacts. When they are missing,
# fall back to the lab convention: build name = ${BUILD_NAME}, build number = the run number at the end of the tag (<tree12>-<run>).
TAG="$(echo "$HIT" | jq -r '.[0].path | split("/") | .[-2]')"
BN_PROP="$(echo "$HIT" | jq -r '.[0].props["build.name"][0] // ""')"
BNUM_PROP="$(echo "$HIT" | jq -r '.[0].props["build.number"][0] // ""')"
set_output build-name "${BN_PROP:-$BUILD_NAME}"
set_output build-number "${BNUM_PROP:-${TAG##*-}}"
log "already built: ${PATH_IN_REPO}"

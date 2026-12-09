#!/usr/bin/env bash
# Push a locally built image to Artifactory AND record it, with all its layers, in the build-info.
# Usage: publish-image.sh <host/repo-key/name:tag>
# Needs: `docker login` done, JFrog CLI configured, JFROG_CLI_BUILD_NAME / JFROG_CLI_BUILD_NUMBER / JFROG_CLI_BUILD_PROJECT in the env.
# Why not `jf docker push`? On a BuildKit-built image it warns "No layer(s) was found", and `jf rt build-publish`
# then publishes a build with ZERO artifacts and exits 0 - the promotion step fails one step later, far from the cause.
source "$(dirname "$0")/../lib/common.sh"
IMAGE="${1:?usage: publish-image.sh <host/repo-key/name:tag>}"
need JFROG_CLI_BUILD_NAME JFROG_CLI_BUILD_NUMBER

REPO="$(echo "$IMAGE" | cut -d/ -f2)"
docker push "$IMAGE"
DIGEST="$(docker inspect --format '{{index .RepoDigests 0}}' "$IMAGE" | sed 's/.*@//')"
[ -n "$DIGEST" ] || die "could not read the digest of $IMAGE after the push"
# the file must hold exactly: <image>:<tag>@sha256:<digest>
echo "${IMAGE}@${DIGEST}" > "${RUNNER_TEMP:-/tmp}/image-digest.txt"
jf rt build-docker-create "$REPO" --image-file "${RUNNER_TEMP:-/tmp}/image-digest.txt"
log "recorded ${IMAGE} (${DIGEST}) in build ${JFROG_CLI_BUILD_NAME}/${JFROG_CLI_BUILD_NUMBER}; run 'jf rt build-publish' to publish it"

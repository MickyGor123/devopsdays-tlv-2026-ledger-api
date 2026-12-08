#!/usr/bin/env bash
# Mock CD controller step. It deploys NOTHING - the lab never touches a real environment.
# A real controller would roll the verified image out here.
set -euo pipefail
IMAGE="${1:?usage: mock-cd.sh <image-reference> <environment>}"
ENVIRONMENT="${2:?usage: mock-cd.sh <image-reference> <environment>}"
echo "[mock-cd] would deploy ${IMAGE} to ${ENVIRONMENT}"
echo "[mock-cd] simulated rollout complete (no environment was changed)"

#!/usr/bin/env bash
# Build the two robotics images from the repository root (the build context): robotics-humble:latest, px4-sitl:latest.
#
# Usage: scripts/build.sh                     both environments
#        scripts/build.sh robotics-humble     only this one (or px4-sitl)
#        TORCH_VARIANT=cpu scripts/build.sh robotics-humble    smaller image: CPU PyTorch (or "none": no ML layer)
#
# Only creates or re-tags images; never removes images, containers or volumes. After a rebuild, run
# `robotics-env recreate <env>` so the persistent container uses the new image.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0   # classic builder if buildx is missing
ARGS=(--build-arg "UID=$(id -u)" --build-arg "GID=$(id -g)")
declare -A FILE=([robotics-humble]=robotics-humble/Dockerfile [px4-sitl]=px4-sitl/Dockerfile)

[ $# -gt 0 ] || set -- robotics-humble px4-sitl
for env in "$@"; do
  [ -n "${FILE[$env]+x}" ] || { echo "build.sh: unknown environment '$env' (robotics-humble, px4-sitl)" >&2; exit 2; }
  extra=()
  if [ "$env" = robotics-humble ] && [ -n "${TORCH_VARIANT:-}" ]; then extra=(--build-arg "TORCH_VARIANT=$TORCH_VARIANT"); fi
  echo "== building $env:latest (${FILE[$env]})"
  docker build "${ARGS[@]}" "${extra[@]}" -t "$env:latest" -f "$ROOT/${FILE[$env]}" "$ROOT"
done

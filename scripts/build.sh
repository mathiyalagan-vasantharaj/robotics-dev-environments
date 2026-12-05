#!/usr/bin/env bash
# Build the robotics Docker images from the repository root (the build context).
#
# Usage: scripts/build.sh                     the two main environments: robotics-humble px4-sitl
#        scripts/build.sh <env> [...]         only these
#        scripts/build.sh all                 main environments + extras (ur5-benchmark, gazebo-python)
#        TORCH_VARIANT=cpu scripts/build.sh robotics-humble    smaller image: CPU PyTorch (or "none": no ML layer)
#
# Each image gets :latest and a dated tag. Only creates or re-tags images; never removes images, containers
# or volumes.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DATE=$(date +%Y%m%d)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0   # classic builder if buildx is missing
ARGS=(--build-arg "UID=$(id -u)" --build-arg "GID=$(id -g)")

# env -> "image dated-tag dockerfile"
declare -A SPEC=(
  [robotics-humble]="robotics-humble humble-$DATE robotics-humble/Dockerfile"
  [px4-sitl]="px4-sitl v1.18-$DATE px4-sitl/Dockerfile"
  [ur5-benchmark]="robotics-ur5-bench $DATE extras/ur5-bench/Dockerfile"
  [gazebo-python]="robotics-gazebo-harmonic 8-$DATE extras/gazebo-harmonic/Dockerfile"
)
MAIN=(robotics-humble px4-sitl)
EXTRAS=(ur5-benchmark gazebo-python)

build() {
  local env=$1 image tag file extra=()
  [ -n "${SPEC[$env]+x}" ] || { echo "build.sh: unknown environment '$env' (known: ${!SPEC[*]})" >&2; exit 2; }
  read -r image tag file <<<"${SPEC[$env]}"
  if [ "$env" = robotics-humble ] && [ -n "${TORCH_VARIANT:-}" ]; then extra=(--build-arg "TORCH_VARIANT=$TORCH_VARIANT"); fi
  echo "== building $image:$tag ($file)"
  docker build "${ARGS[@]}" "${extra[@]}" -t "$image:$tag" -t "$image:latest" -f "$ROOT/$file" "$ROOT"
}

if [ $# -eq 0 ]; then set -- "${MAIN[@]}"; elif [ "$1" = all ]; then set -- "${MAIN[@]}" "${EXTRAS[@]}"; fi
for e in "$@"; do build "$e"; done

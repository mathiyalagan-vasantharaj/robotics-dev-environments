#!/usr/bin/env bash
# Build this folder's image (the folder is the build context). Then ./run.sh recreate so the container uses it.
# TORCH_VARIANT=cu126 (default) | cpu | none   for robotics-humble's PyTorch layer.
set -euo pipefail
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
# shellcheck source=/dev/null
. "$HERE/environment.conf"
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0   # classic builder if buildx is missing
extra=(); [ -n "${TORCH_VARIANT:-}" ] && extra=(--build-arg "TORCH_VARIANT=$TORCH_VARIANT")
docker build --build-arg "UID=$(id -u)" --build-arg "GID=$(id -g)" "${extra[@]}" -t "$IMAGE" "$HERE"

#!/usr/bin/env bash
# Build robotics-python-base, robotics-mujoco, robotics-pybullet, robotics-ur5-bench and robotics-gazebo-harmonic.
# Only creates NEW images with robotics-* names; never touches existing images or containers.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DATE=$(date +%Y%m%d)
# Use BuildKit when the buildx plugin exists, otherwise the classic builder (same result).
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0
UID_ARGS=(--build-arg UID="$(id -u)" --build-arg GID="$(id -g)")
docker build "${UID_ARGS[@]}" -t robotics-python-base:py3.11-"$DATE" -t robotics-python-base:latest -f "$ROOT/python-sims/python-base/Dockerfile" "$ROOT"
docker build -t robotics-mujoco:3.17.0-"$DATE" -t robotics-mujoco:latest -f "$ROOT/python-sims/mujoco/Dockerfile" "$ROOT"
docker build -t robotics-pybullet:3.2.7-"$DATE" -t robotics-pybullet:latest -f "$ROOT/python-sims/pybullet/Dockerfile" "$ROOT"
docker build -t robotics-ur5-bench:"$DATE" -t robotics-ur5-bench:latest -f "$ROOT/python-sims/ur5-bench/Dockerfile" "$ROOT"
docker build "${UID_ARGS[@]}" -t robotics-gazebo-harmonic:8-"$DATE" -t robotics-gazebo-harmonic:latest -f "$ROOT/python-sims/gazebo-harmonic/Dockerfile" "$ROOT"
# Optional: skip with WITH_VISION_RL=0 (adds ~2 GB: PyTorch CPU, OpenCV, Gymnasium, Stable-Baselines3).
if [ "${WITH_VISION_RL:-1}" = 1 ]; then
  docker build -t robotics-vision-rl:cpu-"$DATE" -t robotics-vision-rl:latest -f "$ROOT/python-sims/vision-rl/Dockerfile" "$ROOT"
fi

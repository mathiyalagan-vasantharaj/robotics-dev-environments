#!/usr/bin/env bash
# Build robotics-ros-jazzy-base and robotics-ros-jazzy-gazebo.
# Only creates NEW images with robotics-* names; never touches existing images or containers.
# Optional: WITH_NAV=1 ./scripts/build-jazzy.sh  (adds Nav2, slam_toolbox, robot_localization)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DATE=$(date +%Y%m%d)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0
docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" --build-arg WITH_NAV="${WITH_NAV:-0}" \
  -t robotics-ros-jazzy-base:jazzy-"$DATE" -t robotics-ros-jazzy-base:latest -f "$ROOT/environments/jazzy/ros-base/Dockerfile" "$ROOT"
docker build -t robotics-ros-jazzy-gazebo:jazzy-harmonic-"$DATE" -t robotics-ros-jazzy-gazebo:latest -f "$ROOT/environments/jazzy/gazebo/Dockerfile" "$ROOT"
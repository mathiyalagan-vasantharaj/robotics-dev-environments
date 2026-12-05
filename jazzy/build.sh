#!/usr/bin/env bash
# Optional, not used on the reference machine (ROS 2 Humble is the only maintained distribution).
# Builds robotics-ros-jazzy-base and robotics-ros-jazzy-gazebo; each Dockerfile's folder is its build context.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0
docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" --build-arg WITH_NAV="${WITH_NAV:-0}" \
  -t robotics-ros-jazzy-base:latest "$HERE/ros-base"
docker build -t robotics-ros-jazzy-gazebo:latest "$HERE/gazebo"

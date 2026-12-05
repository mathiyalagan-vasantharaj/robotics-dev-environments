#!/usr/bin/env bash
# Build the reusable Humble images: robotics-ros-humble-base, robotics-ros-humble-gazebo (Gazebo Fortress)
# and robotics-ros-humble-nav (Nav2, SLAM, TurtleBot3, Gazebo Classic).
# Never touches other images or containers.
# Optional: WITH_NAV=1 also adds Nav2 packages (no simulator) to the base image; usually use robotics-ros-humble-nav.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DATE=$(date +%Y%m%d)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0
docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" --build-arg WITH_NAV="${WITH_NAV:-0}" \
  -t robotics-ros-humble-base:humble-"$DATE" -t robotics-ros-humble-base:latest -f "$ROOT/environments/humble/ros-base/Dockerfile" "$ROOT"
docker build -t robotics-ros-humble-gazebo:humble-fortress-"$DATE" -t robotics-ros-humble-gazebo:latest \
  -f "$ROOT/environments/humble/gazebo/Dockerfile" "$ROOT"
docker build -t robotics-ros-humble-nav:humble-nav2-"$DATE" -t robotics-ros-humble-nav:latest \
  -f "$ROOT/environments/humble/nav/Dockerfile" "$ROOT"

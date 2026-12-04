#!/usr/bin/env bash
# Build the NEW reusable Humble images: robotics-ros-humble-base and robotics-ros-humble-gazebo (Gazebo Fortress).
# Never touches the legacy Humble images/containers (ros_adv_humble, ros_sim_humble*, slamn1-img, ...).
# Optional: WITH_NAV=1 ./scripts/build-humble.sh  (adds Nav2, slam_toolbox, robot_localization)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DATE=$(date +%Y%m%d)
docker buildx version >/dev/null 2>&1 || export DOCKER_BUILDKIT=0
docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" --build-arg WITH_NAV="${WITH_NAV:-0}" \
  -t robotics-ros-humble-base:humble-"$DATE" -t robotics-ros-humble-base:latest -f "$ROOT/environments/humble/ros-base/Dockerfile" "$ROOT"
docker build -t robotics-ros-humble-gazebo:humble-fortress-"$DATE" -t robotics-ros-humble-gazebo:latest \
  -f "$ROOT/environments/humble/gazebo/Dockerfile" "$ROOT"
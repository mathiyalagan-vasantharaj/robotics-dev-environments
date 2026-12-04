#!/usr/bin/env bash
# Start a robotics-* environment with one command (works without the Docker Compose plugin).
# Each run creates a fresh container that is removed on exit (--rm); legacy containers are never touched.
#
# Usage: robotics-env.sh list
#        robotics-env.sh <environment> [command ...]     default command: interactive bash
# Environments: ros-humble, gazebo, mujoco, pybullet, gazebo-python, ur5-benchmark, vision-rl
# Variables: ROBOTICS_ROOT (default ~/robotics), ROBOTICS_WORKSPACE (default $ROBOTICS_ROOT/projects) -> /workspace
# Note: symlinked folders inside the workspace (e.g. projects/turtlebot3-nav2-slam-rl) do not resolve inside
# the container; set ROBOTICS_WORKSPACE to the real path instead.
# GUI: run scripts/x11-allow.sh once per login session, then start GUI programs (rviz2, ign gazebo) inside.
set -euo pipefail

ROOT="${ROBOTICS_ROOT:-$HOME/robotics}"
WS="${ROBOTICS_WORKSPACE:-$ROOT/projects}"

declare -A IMAGE=(
  [ros-humble]=robotics-ros-humble-base:latest
  [gazebo]=robotics-ros-humble-gazebo:latest
  [mujoco]=robotics-mujoco:latest
  [pybullet]=robotics-pybullet:latest
  [gazebo-python]=robotics-gazebo-harmonic:latest
  [ur5-benchmark]=robotics-ur5-bench:latest
  [vision-rl]=robotics-vision-rl:latest
)
declare -A NAME=(
  [ros-humble]=robotics-ros-humble-dev
  [gazebo]=robotics-gazebo-sim
  [mujoco]=robotics-mujoco
  [pybullet]=robotics-pybullet
  [gazebo-python]=robotics-gazebo-python
  [ur5-benchmark]=robotics-ur5-benchmark
  [vision-rl]=robotics-vision-rl
)
ORDER="ros-humble gazebo mujoco pybullet gazebo-python ur5-benchmark vision-rl"

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; }

if [ $# -eq 0 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then usage; exit 0; fi
if [ "$1" = "list" ]; then
  for e in $ORDER; do
    if id=$(docker image inspect -f '{{.Id}}' "${IMAGE[$e]}" 2>/dev/null); then st="built ${id:7:12}"; else st="not built"; fi
    printf '%-14s %-38s %s\n' "$e" "${IMAGE[$e]}" "$st"
  done
  exit 0
fi

env="$1"; shift
if [ -z "${IMAGE[$env]+x}" ]; then echo "unknown environment '$env' (try: list)" >&2; exit 2; fi
if ! docker image inspect "${IMAGE[$env]}" >/dev/null 2>&1; then
  echo "${IMAGE[$env]} is not built; see README.md (scripts/build-*.sh)" >&2; exit 3
fi
if [ "$env" != ur5-benchmark ] && [ ! -d "$WS" ]; then
  echo "workspace $WS does not exist (set ROBOTICS_WORKSPACE to an existing folder)" >&2; exit 5
fi
if [ "$env" = ur5-benchmark ] && [ ! -d "$ROOT/projects/ur5-multi-simulator-benchmark" ]; then
  echo "$ROOT/projects/ur5-multi-simulator-benchmark does not exist" >&2; exit 5
fi
if docker container inspect "${NAME[$env]}" >/dev/null 2>&1; then
  echo "container ${NAME[$env]} is already running: docker exec -it ${NAME[$env]} bash" >&2; exit 4
fi

args=(--rm --init -e TINI_SUBREAPER=1 --name "${NAME[$env]}" --user "$(id -u):$(id -g)" --ipc host
      -e "DISPLAY=${DISPLAY:-}" -v /tmp/.X11-unix:/tmp/.X11-unix:ro)
[ -t 0 ] && [ -t 1 ] && args+=(-it)
case "$env" in
  ur5-benchmark)
    args+=(--network none -v "$ROOT/projects/ur5-multi-simulator-benchmark:/workspace" -w /workspace) ;;
  gazebo)
    args+=(--network host -v "$WS:/workspace" -v robotics-ign-cache:/home/dev/.ignition) ;;
  *)
    args+=(--network host -v "$WS:/workspace") ;;
esac
[ $# -eq 0 ] && set -- bash
exec docker run "${args[@]}" "${IMAGE[$env]}" "$@"

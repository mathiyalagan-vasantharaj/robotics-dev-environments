#!/usr/bin/env bash
# robotics-env: start and stop the robotics-* Docker environments (no Docker Compose needed).
#
# Usage:
#   robotics-env list                          environments and whether their image is built
#   robotics-env status                        running robotics-env containers
#   robotics-env [--gpu] <env> [command ...]   interactive (default: bash), container removed on exit
#   robotics-env [--gpu] start <env>           start in the background
#   robotics-env shell <env>                   another shell in a running background environment
#   robotics-env stop <env>                    stop a background environment (it is removed; data persists)
#
# Environments: ros-humble, gazebo, nav, mujoco, pybullet, gazebo-python, ur5-benchmark, vision-rl
# Persistent data: ROBOTICS_WORKSPACE (default ~/robotics/projects) is mounted at /workspace; simulator model
#   caches live in named volumes (robotics-ign-cache, robotics-gazebo-classic-cache). Nothing else is kept.
# Variables: ROBOTICS_ROOT (default ~/robotics), ROBOTICS_WORKSPACE.
# GUI: run scripts/x11-allow.sh once per login session. /dev/dri is passed through for Mesa acceleration.
# --gpu: NVIDIA GPU (needs the NVIDIA Container Toolkit on the host).
# Safety: this script only creates containers with --rm and only stops containers it created itself
#   (label org.robotics.launcher=robotics-env). It never removes images, volumes or other containers.
# Note: symlinked folders inside the workspace do not resolve in the container; set ROBOTICS_WORKSPACE to the real path.
set -euo pipefail

ROOT="${ROBOTICS_ROOT:-$HOME/robotics}"
WS="${ROBOTICS_WORKSPACE:-$ROOT/projects}"
LABEL=org.robotics.launcher=robotics-env

declare -A IMAGE=(
  [ros-humble]=robotics-ros-humble-base:latest
  [gazebo]=robotics-ros-humble-gazebo:latest
  [nav]=robotics-ros-humble-nav:latest
  [mujoco]=robotics-mujoco:latest
  [pybullet]=robotics-pybullet:latest
  [gazebo-python]=robotics-gazebo-harmonic:latest
  [ur5-benchmark]=robotics-ur5-bench:latest
  [vision-rl]=robotics-vision-rl:latest
)
declare -A NAME=(
  [ros-humble]=robotics-ros-humble-dev
  [gazebo]=robotics-gazebo-sim
  [nav]=robotics-ros-humble-nav
  [mujoco]=robotics-mujoco
  [pybullet]=robotics-pybullet
  [gazebo-python]=robotics-gazebo-python
  [ur5-benchmark]=robotics-ur5-benchmark
  [vision-rl]=robotics-vision-rl
)
declare -A PURPOSE=(
  [ros-humble]="ROS 2 Humble: MoveIt 2, ros2_control, UR"
  [gazebo]="ROS 2 Humble + Gazebo Fortress, UR simulation, PyBullet"
  [nav]="ROS 2 Humble + Nav2, SLAM, TurtleBot3, Gazebo Classic"
  [mujoco]="MuJoCo 3.17 (Python)"
  [pybullet]="PyBullet 3.2.7 (Python)"
  [gazebo-python]="Gazebo Harmonic Python API, no ROS"
  [ur5-benchmark]="UR5 multi-simulator benchmark runner"
  [vision-rl]="OpenCV, PyTorch CPU, Gymnasium, Stable-Baselines3"
)
ORDER="ros-humble gazebo nav mujoco pybullet gazebo-python ur5-benchmark vision-rl"

die() { echo "robotics-env: $*" >&2; exit "${2:-1}"; }
usage() { sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; }
check_env() {
  [ -n "${IMAGE[$1]+x}" ] || die "unknown environment '$1' (try: robotics-env list)" 2
}
ours() {  # true if the named container exists and was created by this script
  [ "$(docker container inspect -f '{{index .Config.Labels "org.robotics.launcher"}}' "$1" 2>/dev/null)" = robotics-env ]
}

GPU=0
if [ "${1:-}" = --gpu ]; then GPU=1; shift; fi
[ $# -gt 0 ] || { usage; exit 0; }

case "$1" in
  -h|--help) usage; exit 0 ;;
  list)
    for e in $ORDER; do
      if id=$(docker image inspect -f '{{.Id}}' "${IMAGE[$e]}" 2>/dev/null); then st="built ${id:7:12}"; else st="not built"; fi
      printf '%-14s %-36s %-20s %s\n' "$e" "${IMAGE[$e]}" "$st" "${PURPOSE[$e]}"
    done
    exit 0 ;;
  status)
    docker ps --filter "label=$LABEL" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
    exit 0 ;;
  shell)
    check_env "${2:-}"; n=${NAME[$2]}
    ours "$n" || die "$2 is not running in the background (start it with: robotics-env start $2)" 4
    exec docker exec -it "$n" bash ;;
  stop)
    check_env "${2:-}"; n=${NAME[$2]}
    if docker container inspect "$n" >/dev/null 2>&1; then
      ours "$n" || die "container $n was not created by robotics-env; not touching it" 4
      docker stop "$n" >/dev/null && echo "stopped $n (removed; workspace and cache volumes are kept)"
    else
      echo "$2 is not running"
    fi
    exit 0 ;;
esac

MODE=run
if [ "$1" = start ]; then MODE=start; shift; check_env "${1:-}"; fi
env="$1"; shift
check_env "$env"
docker image inspect "${IMAGE[$env]}" >/dev/null 2>&1 || die "${IMAGE[$env]} is not built; see README.md (scripts/build-*.sh)" 3
docker container inspect "${NAME[$env]}" >/dev/null 2>&1 \
  && die "container ${NAME[$env]} already exists; use 'robotics-env shell $env' or 'robotics-env stop $env'" 4

if [ "$env" = ur5-benchmark ]; then MOUNT="$ROOT/projects/ur5-multi-simulator-benchmark"; else MOUNT="$WS"; fi
[ -d "$MOUNT" ] || die "workspace $MOUNT does not exist (set ROBOTICS_WORKSPACE to an existing folder)" 5

args=(--rm --init -e TINI_SUBREAPER=1 --name "${NAME[$env]}" --label "$LABEL" --user "$(id -u):$(id -g)" --ipc host
      -e "DISPLAY=${DISPLAY:-}" -e QT_X11_NO_MITSHM=1 -v /tmp/.X11-unix:/tmp/.X11-unix:ro -v "$MOUNT:/workspace" -w /workspace)
if [ -d /dev/dri ]; then
  args+=(--device /dev/dri)
  for g in video render; do gid=$(getent group "$g" | cut -d: -f3) && [ -n "$gid" ] && args+=(--group-add "$gid"); done
fi
case "$env" in
  ur5-benchmark) args+=(--network none) ;;
  gazebo)        args+=(--network host -v robotics-ign-cache:/home/dev/.ignition) ;;
  nav)           args+=(--network host -v robotics-gazebo-classic-cache:/home/dev/.gazebo) ;;
  *)             args+=(--network host) ;;
esac
if [ "$GPU" = 1 ]; then
  docker info --format '{{json .Runtimes}}' | grep -q nvidia \
    || die "--gpu needs the NVIDIA Container Toolkit (not installed): see docs/workstation-layout.md#gui-and-gpu" 6
  args+=(--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all -e __NV_PRIME_RENDER_OFFLOAD=1 -e __GLX_VENDOR_LIBRARY_NAME=nvidia)
fi

if [ "$MODE" = start ]; then
  docker run -d "${args[@]}" "${IMAGE[$env]}" sleep infinity >/dev/null
  echo "started ${NAME[$env]}; open a shell: robotics-env shell $env; stop: robotics-env stop $env"
  exit 0
fi
[ -t 0 ] && [ -t 1 ] && args+=(-it)
[ $# -eq 0 ] && set -- bash
exec docker run "${args[@]}" "${IMAGE[$env]}" "$@"

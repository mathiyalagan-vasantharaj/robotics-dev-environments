#!/usr/bin/env bash
# robotics-env: start, enter and stop the two robotics Docker environments (works without Docker Compose).
#
# Usage:
#   robotics-env list                            environments, images and whether they are built
#   robotics-env status                          running robotics-env containers
#   robotics-env [options] <env> [command ...]   interactive session (default: bash); removed on exit
#   robotics-env [options] enter <env>           start the persistent container (create it if missing) and open a shell
#   robotics-env [options] start <env>           start the persistent container in the background
#   robotics-env shell <env> [command ...]       shell (or command) in the running container
#   robotics-env stop <env>|all                  stop the container (it is kept; your data persists)
#   robotics-env recreate <env>                  remove the container so the next enter/start creates it from the current image
# Short commands (scripts/install-commands.sh): robotics, px4, robotics-stop, px4-stop
#
# Environments: robotics-humble   ROS 2 Humble, Gazebo Fortress + Classic, MoveIt 2, Nav2, SLAM, TurtleBot3,
#                                  MuJoCo, PyBullet, PyTorch   (container robotics-humble)
#               px4-sitl          PX4 SITL, Gazebo Harmonic, Micro XRCE-DDS Agent v2.4.2   (container px4-sitl)
# Options:
#   --gpu               NVIDIA GPU. With the NVIDIA Container Toolkit: full GPU (CUDA + OpenGL).
#                       Without it: CUDA/compute only, by passing the driver devices and libraries through.
#   --device <path>     pass a host device, e.g. --device /dev/ttyACM0 (PX4 board, TurtleBot3 OpenCR); repeatable
#   --workspace <dir>   host folder mounted read-write (default: $ROBOTICS_WORKSPACE or ~/robotics/projects)
#   --mount-at <path>   where the workspace appears in the container (default /workspace)
#   --root              run as root instead of your user (only for old workspaces with root-owned files)
#   -e NAME=value       extra environment variable, e.g. -e ROS_DOMAIN_ID=7; repeatable
# Mounts: --workspace (default ~/robotics/projects) at /workspace; ~/robotics/workspaces (ROS 2 workspaces) at
#   /workspaces in the two main environments; targets of top-level symlinks in the workspace at their host paths.
# Persistent data: the workspace bind mount, plus named volumes for simulator caches and the PX4 build:
#   robotics-ign-cache, robotics-gazebo-classic-cache, robotics-gz-cache, robotics-px4-build, robotics-ccache.
# px4-sitl: the PX4 source tree $PX4_DIR (default ~/robotics/simulators/px4-autopilot) is mounted at /px4; its
#   build/ folder is replaced by the robotics-px4-build volume, so host builds are never overwritten.
# GUI: run scripts/x11-allow.sh once per login session. /dev/dri is passed through for Mesa/Intel acceleration.
# ROS 2: host network + host IPC, ROS_DOMAIN_ID=43, ROS_LOCALHOST_ONLY=1 (same values for native Isaac Sim).
#   Override for one session with -e, e.g. robotics-env -e ROS_DOMAIN_ID=7 robotics-humble.
# Containers: one persistent container per environment (robotics-humble, px4-sitl), label
#   org.robotics.launcher=robotics-env; only those are ever stopped or recreated. Images and volumes are never removed.
#   "robotics-env <env>" without enter/start runs a throw-away (--rm) container instead.
set -euo pipefail

ROOT="${ROBOTICS_ROOT:-$HOME/robotics}"
WS="${ROBOTICS_WORKSPACE:-$ROOT/projects}"
WS_DIR="${ROBOTICS_WORKSPACE_DIR:-/workspace}"
PX4_SRC="${PX4_DIR:-$ROOT/simulators/px4-autopilot}"
LABEL=org.robotics.launcher=robotics-env

declare -A IMAGE=(
  [robotics-humble]=robotics-humble:latest
  [px4-sitl]=px4-sitl:latest
)
declare -A PURPOSE=(
  [robotics-humble]="main: ROS 2 Humble, RViz2, MoveIt 2, UR, Fortress + Classic, Nav2, SLAM, TB3, MuJoCo, PyBullet, PyTorch"
  [px4-sitl]="main: PX4 SITL toolchain, Gazebo Harmonic, ros_gz (Harmonic), Micro XRCE-DDS Agent v2.4.2, ROS 2 Humble"
)
declare -A ALIAS=([humble]=robotics-humble [ros-humble]=robotics-humble [gazebo]=robotics-humble [nav]=robotics-humble
                  [mujoco]=robotics-humble [pybullet]=robotics-humble [ml]=robotics-humble [vision-rl]=robotics-humble
                  [px4]=px4-sitl)
declare -A CNAME=([robotics-humble]=robotics-humble [px4-sitl]=px4-sitl)
ORDER="robotics-humble px4-sitl"

die() { echo "robotics-env: $1" >&2; exit "${2:-1}"; }
usage() { sed -n '2,/^set -euo/p' "$0" | grep '^#' | sed 's/^# \{0,1\}//'; }
resolve() {  # prints the canonical environment name or exits 2
  local e="${1:-}"
  if [ -n "${ALIAS[$e]+x}" ]; then
    echo "robotics-env: '$e' is now part of '${ALIAS[$e]}'" >&2; e=${ALIAS[$e]}
  fi
  if [ -z "$e" ] || [ -z "${IMAGE[$e]+x}" ]; then die "unknown environment '${1:-}' (try: robotics-env list)" 2; fi
  echo "$e"
}
cname() { echo "${CNAME[$1]:-robotics-$1}"; }
volume() {  # create a named volume owned by your UID on first use (Docker would create it root-owned)
  docker volume inspect "$1" >/dev/null 2>&1 && return 0
  docker volume create --label "$LABEL" "$1" >/dev/null
  docker run --rm --user 0 --entrypoint chown -v "$1:/v" "${IMAGE[$env]}" "$(id -u):$(id -g)" /v
}
ours() {  # true if the named container exists and was created by this script
  [ "$(docker container inspect -f '{{index .Config.Labels "org.robotics.launcher"}}' "$1" 2>/dev/null)" = robotics-env ]
}

GPU=0 ROOTUSER=0 DEVICES=() ENVS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --gpu) GPU=1; shift ;;
    --root) ROOTUSER=1; shift ;;
    -e|--env) [[ "${2:-}" == *=* ]] || die "-e needs NAME=value"; ENVS+=(-e "$2"); shift 2 ;;
    --device) [ -e "${2:-}" ] || die "--device: '${2:-}' does not exist"; DEVICES+=("$2"); shift 2 ;;
    --workspace) WS="${2:?--workspace needs a folder}"; shift 2 ;;
    --mount-at) WS_DIR="${2:?--mount-at needs a container path}"; shift 2 ;;
    *) break ;;
  esac
done
[ $# -gt 0 ] || { usage; exit 0; }

case "$1" in
  -h|--help|help) usage; exit 0 ;;
  list)
    for e in $ORDER; do
      if id=$(docker image inspect -f '{{.Id}}' "${IMAGE[$e]}" 2>/dev/null); then st="built ${id:7:12}"; else st="not built"; fi
      if ours "$(cname "$e")"; then st="$st, running"; fi
      printf '%-16s %-26s %-28s %s\n' "$e" "${IMAGE[$e]}" "$st" "${PURPOSE[$e]}"
    done
    exit 0 ;;
  status)
    docker ps -a --filter "label=$LABEL" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
    exit 0 ;;
  shell)
    env=$(resolve "${2:-}"); shift 2; n=$(cname "$env")
    ours "$n" || die "$env is not running in the background (start it with: robotics-env start $env)" 4
    [ $# -eq 0 ] && set -- bash
    if [ -t 0 ] && [ -t 1 ]; then exec docker exec -it "$n" "$@"; else exec docker exec -i "$n" "$@"; fi ;;
  recreate)
    env=$(resolve "${2:-}"); n=$(cname "$env")
    if docker container inspect "$n" >/dev/null 2>&1; then
      ours "$n" || die "container $n was not created by robotics-env; not touching it" 4
      docker rm -f "$n" >/dev/null && echo "removed container $n; 'robotics-env enter $env' creates it again"
    else
      echo "$env has no container"
    fi
    exit 0 ;;
  stop)
    if [ "${2:-}" = all ]; then
      mapfile -t ids < <(docker ps -q --filter "label=$LABEL")
      if [ "${#ids[@]}" -gt 0 ]; then docker stop "${ids[@]}" >/dev/null; fi
      echo "stopped all robotics-env containers"; exit 0
    fi
    env=$(resolve "${2:-}"); n=$(cname "$env")
    if docker container inspect "$n" >/dev/null 2>&1; then
      ours "$n" || die "container $n was not created by robotics-env; not touching it" 4
      docker stop -t 5 "$n" >/dev/null && echo "stopped $n (container kept; start again with: robotics-env enter $env)"
    else
      echo "$env is not running"
    fi
    exit 0 ;;
esac

MODE=run
case "$1" in start) MODE=start; shift ;; enter) MODE=enter; shift ;; esac
env=$(resolve "${1:-}"); shift
n=$(cname "$env")
docker image inspect "${IMAGE[$env]}" >/dev/null 2>&1 || die "${IMAGE[$env]} is not built: scripts/build.sh $env" 3
if docker container inspect "$n" >/dev/null 2>&1; then
  [ "$MODE" = run ] && die "container $n exists; use 'robotics-env enter $env' or 'robotics-env shell $env'" 4
  ours "$n" || die "container $n was not created by robotics-env; not touching it" 4
  [ "$(docker container inspect -f '{{.State.Running}}' "$n")" = true ] || docker start "$n" >/dev/null
  if [ "$MODE" = start ]; then echo "$n is running"; exit 0; fi
  if [ -t 0 ] && [ -t 1 ]; then exec docker exec -it "$n" bash; else exec docker exec -i "$n" bash; fi
fi

MOUNT="$WS"
[ -d "$MOUNT" ] || die "workspace $MOUNT does not exist (use --workspace or ROBOTICS_WORKSPACE)" 5
MOUNT=$(readlink -f "$MOUNT")
ROS_WS="${ROBOTICS_ROS_WORKSPACES:-$ROOT/workspaces}"

args=(--init -e TINI_SUBREAPER=1 --name "$n" --label "$LABEL" --ipc host
      -e "DISPLAY=${DISPLAY:-}" -e QT_X11_NO_MITSHM=1 -v /tmp/.X11-unix:/tmp/.X11-unix:ro
      -v "$MOUNT:$WS_DIR" -w "$WS_DIR")
# Top-level symlinks in the workspace (e.g. projects/turtlebot3-nav2-slam-rl -> ~/ros2_turtlebot3) point to absolute
# host paths; mount each target at the same path so the link also resolves inside the container.
for link in "$MOUNT"/*; do
  [ -L "$link" ] || continue
  t=$(readlink -f "$link"); [ -d "$t" ] || continue
  case "$t/" in "$MOUNT"/*) continue ;; esac
  args+=(-v "$t:$t")
done
if [ "$ROOTUSER" = 1 ]; then args+=(--user 0:0 -e HOME=/root); else args+=(--user "$(id -u):$(id -g)"); fi
if [ -d /dev/dri ]; then
  args+=(--device /dev/dri)
  for g in video render dialout; do gid=$(getent group "$g" | cut -d: -f3) && [ -n "$gid" ] && args+=(--group-add "$gid"); done
fi
for d in "${DEVICES[@]}"; do args+=(--device "$d"); done
[ "$env" = robotics-humble ] && args+=(--shm-size 2g)   # PyTorch DataLoader workers
args+=("${ENVS[@]}")

case "$env" in
  robotics-humble)
    volume robotics-ign-cache; volume robotics-gazebo-classic-cache
    [ -d "$ROS_WS" ] && args+=(-v "$(readlink -f "$ROS_WS"):/workspaces")
    args+=(--network host -v robotics-ign-cache:/home/dev/.ignition -v robotics-gazebo-classic-cache:/home/dev/.gazebo) ;;
  px4-sitl)
    [ -d "$PX4_SRC" ] || die "PX4 source $PX4_SRC not found (set PX4_DIR)" 5
    volume robotics-px4-build; volume robotics-gz-cache; volume robotics-ccache
    [ -d "$ROS_WS" ] && args+=(-v "$(readlink -f "$ROS_WS"):/workspaces")
    args+=(--network host -v "$(readlink -f "$PX4_SRC"):/px4" -v robotics-px4-build:/px4/build
           -v robotics-gz-cache:/home/dev/.gz -v robotics-ccache:/home/dev/.ccache) ;;
  *)             args+=(--network host) ;;
esac

if [ "$GPU" = 1 ]; then
  if docker info --format '{{json .Runtimes}}' | grep -q '"nvidia"'; then
    args+=(--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all -e __NV_PRIME_RENDER_OFFLOAD=1 -e __GLX_VENDOR_LIBRARY_NAME=nvidia)
  elif [ -e /dev/nvidiactl ]; then
    # No NVIDIA Container Toolkit: pass the driver's device nodes and user-space compute libraries through.
    echo "robotics-env: NVIDIA Container Toolkit not installed; GPU limited to CUDA/compute (no OpenGL)" >&2
    for d in /dev/nvidia0 /dev/nvidiactl /dev/nvidia-uvm /dev/nvidia-uvm-tools /dev/nvidia-modeset; do
      [ -e "$d" ] && args+=(--device "$d")
    done
    for lib in libcuda.so.1 libnvidia-ml.so.1 libnvidia-ptxjitcompiler.so.1 libnvidia-nvvm.so.4; do
      p=$(ldconfig -p | awk -v l="$lib" '$1 == l && /x86-64/ && !f {print $NF; f=1}')
      [ -n "$p" ] && args+=(-v "$(readlink -f "$p"):/usr/local/nvidia/lib64/$lib:ro")
    done
    command -v nvidia-smi >/dev/null && args+=(-v "$(command -v nvidia-smi):/usr/local/nvidia/bin/nvidia-smi:ro")
    args+=(-e LD_LIBRARY_PATH=/usr/local/nvidia/lib64 -e PATH=/usr/local/nvidia/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin)
  else
    die "--gpu: no NVIDIA driver found on this host" 6
  fi
fi

if [ "$MODE" != run ]; then
  docker run -d --restart no "${args[@]}" "${IMAGE[$env]}" sleep infinity >/dev/null
  if [ "$MODE" = start ]; then echo "created and started $n; enter: robotics-env enter $env; stop: robotics-env stop $env"; exit 0; fi
  if [ -t 0 ] && [ -t 1 ]; then exec docker exec -it "$n" bash; else exec docker exec -i "$n" bash; fi
fi
args+=(--rm)
[ -t 0 ] && [ -t 1 ] && args+=(-it)
[ $# -eq 0 ] && set -- bash
exec docker run "${args[@]}" "${IMAGE[$env]}" "$@"

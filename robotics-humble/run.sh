#!/usr/bin/env bash
# Start, enter and stop this folder's Docker environment (settings: environment.conf next to this script).
#
#   ./run.sh                enter: start the container if needed (create it on first use) and open a shell
#   ./run.sh stop           stop the container (it is kept; data lives in the mounts)
#   ./run.sh start          start in the background without opening a shell
#   ./run.sh exec CMD ...   run a command in the running container
#   ./run.sh recreate       remove the container; the next ./run.sh creates it from the current image (after ./build.sh)
#   ./run.sh status
# The container is persistent and runs as your user. Mounts: ~/robotics -> /workspace (targets of top-level
# symlinks there are mounted at their host paths), the X11 socket, /dev/dri, the NVIDIA GPU, host network + host IPC
# (ROS 2 with ROS_DOMAIN_ID=43, ROS_LOCALHOST_ONLY=1, shared with native Isaac Sim), plus the extras in environment.conf.
set -euo pipefail
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
# shellcheck source=/dev/null
. "$HERE/environment.conf"          # NAME, IMAGE, PROJECTS, VOLUMES (name:path), BINDS (host:container), EXTRA_ARGS
LABEL=org.robotics.launcher=robotics-env
die() { echo "$NAME: $1" >&2; exit "${2:-1}"; }
HOST_GROUPS="video render dialout"   # host groups passed into the container (GPU, /dev/dri, serial devices)
exists() { docker container inspect "$NAME" >/dev/null 2>&1; }
running() { [ "$(docker container inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" = true ]; }
ours() { [ "$(docker container inspect -f '{{index .Config.Labels "org.robotics.launcher"}}' "$NAME" 2>/dev/null)" = robotics-env ]; }
shell() { if [ -t 0 ] && [ -t 1 ]; then exec docker exec -it "$NAME" "$@"; else exec docker exec -i "$NAME" "$@"; fi; }

create() {
  docker image inspect "$IMAGE" >/dev/null 2>&1 || die "image $IMAGE not built: run $HERE/build.sh" 3
  [ -d "$PROJECTS" ] || die "projects folder $PROJECTS does not exist" 5
  local p; p=$(readlink -f "$PROJECTS")
  local a=(-d --name "$NAME" --label "$LABEL" --restart no --init -e TINI_SUBREAPER=1
           --user "$(id -u):$(id -g)" --network host --ipc host
           -e "DISPLAY=${DISPLAY:-:0}" -e QT_X11_NO_MITSHM=1 -v /tmp/.X11-unix:/tmp/.X11-unix:ro
           -v "$p:/workspace" -w "${WORKDIR:-/workspace}")
  local l t
  for l in "$p"/*; do   # symlinked projects (e.g. -> ~/robotics/turtlebot3-nav2-slam-rl) also resolve inside the container
    [ -L "$l" ] || continue; t=$(readlink -f "$l"); [ -d "$t" ] || continue
    case "$t/" in "$p"/*) continue ;; esac
    a+=(-v "$t:$t")
  done
  local v
  for v in "${VOLUMES[@]}"; do   # named volumes, created owned by you (Docker would create them root-owned)
    if ! docker volume inspect "${v%%:*}" >/dev/null 2>&1; then
      docker volume create --label "$LABEL" "${v%%:*}" >/dev/null
      docker run --rm --user 0 --entrypoint chown -v "${v%%:*}:/v" "$IMAGE" "$(id -u):$(id -g)" /v
    fi
    a+=(-v "$v")
  done
  for v in "${BINDS[@]}"; do [ -e "$(readlink -f "${v%%:*}")" ] || die "missing ${v%%:*}" 5; a+=(-v "$(readlink -f "${v%%:*}"):${v#*:}"); done
  if [ -d /dev/dri ]; then
    a+=(--device /dev/dri)
    local g gid; for g in $HOST_GROUPS; do gid=$(getent group "$g" | cut -d: -f3) && [ -n "$gid" ] && a+=(--group-add "$gid"); done
  fi
  if docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q '"nvidia"'; then
    a+=(--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all -e __NV_PRIME_RENDER_OFFLOAD=1 -e __GLX_VENDOR_LIBRARY_NAME=nvidia)
  elif [ -e /dev/nvidiactl ]; then   # no NVIDIA Container Toolkit: CUDA/compute only (driver devices + libraries)
    local d lib q
    for d in /dev/nvidia0 /dev/nvidiactl /dev/nvidia-uvm /dev/nvidia-uvm-tools /dev/nvidia-modeset; do [ -e "$d" ] && a+=(--device "$d"); done
    for lib in libcuda.so.1 libnvidia-ml.so.1 libnvidia-ptxjitcompiler.so.1 libnvidia-nvvm.so.4; do
      q=$(ldconfig -p | awk -v l="$lib" '$1 == l && /x86-64/ && !f {print $NF; f=1}')
      [ -n "$q" ] && a+=(-v "$(readlink -f "$q"):/usr/local/nvidia/lib64/$lib:ro")
    done
    command -v nvidia-smi >/dev/null && a+=(-v "$(command -v nvidia-smi):/usr/local/nvidia/bin/nvidia-smi:ro")
    a+=(-e LD_LIBRARY_PATH=/usr/local/nvidia/lib64 -e PATH=/usr/local/nvidia/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin)
  fi
  a+=("${EXTRA_ARGS[@]}")
  docker run "${a[@]}" "$IMAGE" sleep infinity >/dev/null
  echo "$NAME: container created"
}
name_groups() {   # give the passed-in host group IDs a name inside the container (else: "groups: cannot find name for group ID")
  local g gid script=""
  for g in $HOST_GROUPS; do
    gid=$(getent group "$g" | cut -d: -f3) || continue; [ -n "$gid" ] || continue
    script+="getent group $gid >/dev/null || { getent group $g >/dev/null && groupadd -g $gid host-$g || groupadd -g $gid $g; }; "
  done
  if [ -n "$script" ]; then docker exec -u 0 "$NAME" sh -c "$script" >/dev/null 2>&1 || true; fi
}
up() {
  if exists; then ours || die "a container named $NAME exists but was not created by this script; not touching it" 4
                  running || docker start "$NAME" >/dev/null
  else create; fi
  name_groups
  if [ -n "${DISPLAY:-}" ] && command -v xhost >/dev/null; then xhost +SI:localuser:"$USER" >/dev/null 2>&1 || true; fi
}

case "${1:-enter}" in
  enter) up; shell bash ;;
  start) up; echo "$NAME is running" ;;
  exec) shift; running || die "not running (./run.sh start)" 4; shell "$@" ;;
  stop) if running; then docker stop -t 5 "$NAME" >/dev/null; echo "$NAME stopped (container kept)"; else echo "$NAME is not running"; fi ;;
  recreate) if exists; then ours || die "not created by this script; not touching it" 4; docker rm -f "$NAME" >/dev/null; echo "$NAME removed; ./run.sh creates it again"; else echo "$NAME has no container"; fi ;;
  status) docker ps -a --filter "name=^${NAME}$" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}' ;;
  -h|--help|help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown command '$1' (enter|start|exec|stop|recreate|status)" 2 ;;
esac

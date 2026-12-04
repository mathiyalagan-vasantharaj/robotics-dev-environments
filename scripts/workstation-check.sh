#!/usr/bin/env bash
# Read-only health check of the robotics workstation. Changes nothing: no Docker start/stop/remove,
# no Git writes (GIT_OPTIONAL_LOCKS=0, no fetch). Exit code 1 if a preservation check fails.
#
# Usage: scripts/workstation-check.sh            (defaults match the reference development machine)
#        ROBOTICS_ROOT=/path scripts/workstation-check.sh
set -uo pipefail
export GIT_OPTIONAL_LOCKS=0

ROOT="${ROBOTICS_ROOT:-$HOME/robotics}"
LEGACY_REPO="${LEGACY_REPO:-$HOME/ros2-subject-containers}"
LEGACY_HEAD="${LEGACY_HEAD:-d62e1b6}"
LEGACY_IMAGES="${LEGACY_IMAGES:-ros_adv_humble ros_sim_humble ros_sim_humble_ur_ready ros_sim_humble_ur_gz_ready ros_sim_humble_ur5_path_planning_final slamn1-img}"
LEGACY_CONTAINERS="${LEGACY_CONTAINERS:-ros_adv_container ros_sim_container slamn1}"
ROBOTICS_IMAGES="robotics-python-base robotics-mujoco robotics-pybullet robotics-ur5-bench robotics-gazebo-harmonic robotics-ros-humble-base robotics-ros-humble-gazebo"

fail=0
ok()   { printf '  OK    %s\n' "$*"; }
warn() { printf '  WARN  %s\n' "$*"; }
bad()  { printf '  FAIL  %s\n' "$*"; fail=1; }

echo "== Legacy Humble environment (must be unchanged)"
for i in $LEGACY_IMAGES; do
  if docker image inspect "$i" >/dev/null 2>&1; then ok "image $i"; else bad "image $i missing"; fi
done
for c in $LEGACY_CONTAINERS; do
  if s=$(docker inspect -f '{{.State.Status}} (last start {{.State.StartedAt}})' "$c" 2>/dev/null); then
    ok "container $c: ${s%%.*})"
    while read -r src; do
      [ -z "$src" ] && continue
      if [ -e "$src" ]; then ok "  bind mount source $src"; else bad "  bind mount source $src missing"; fi
    done < <(docker inspect -f '{{range .Mounts}}{{if eq .Type "bind"}}{{println .Source}}{{end}}{{end}}' "$c")
  else
    bad "container $c missing"
  fi
done
if [ -d "$LEGACY_REPO/.git" ]; then
  head=$(git -C "$LEGACY_REPO" rev-parse --short HEAD)
  if [ "$head" = "$LEGACY_HEAD" ]; then ok "legacy repo HEAD $head"; else bad "legacy repo HEAD $head (expected $LEGACY_HEAD)"; fi
else
  bad "legacy repo $LEGACY_REPO missing"
fi

echo "== robotics-* images"
for i in $ROBOTICS_IMAGES; do
  if docker image inspect "$i:latest" >/dev/null 2>&1; then
    ok "$i:latest $(docker image inspect -f '{{.Id}}' "$i:latest" | cut -c8-19)"
  else
    warn "$i:latest not built (see README for the build script)"
  fi
done
left=$(docker ps -a --filter name=robotics- --format '{{.Names}} ({{.Status}})')
if [ -z "$left" ]; then ok "no leftover robotics-* containers"; else warn "robotics-* containers present: $left"; fi

echo "== Workspace links in $ROOT"
while IFS= read -r -d '' l; do
  if [ -e "$l" ]; then ok "${l#"$ROOT"/} -> $(readlink "$l")"; else bad "${l#"$ROOT"/} -> $(readlink "$l") (broken)"; fi
done < <(find "$ROOT" -maxdepth 2 -type l -print0 | sort -z)

echo "== Git repositories under $ROOT"
while IFS= read -r -d '' g; do
  r=$(dirname "$g")
  br=$(git -C "$r" branch --show-current)
  dirty=$(git -C "$r" status --porcelain | wc -l)
  sync=$(git -C "$r" rev-list --left-right --count "@{upstream}...HEAD" 2>/dev/null | awk '{print "behind " $1 ", ahead " $2}')
  msg="${r#"$ROOT"/}: branch $br, ${sync:-no upstream}, $dirty uncommitted"
  if [ "$dirty" -eq 0 ]; then ok "$msg"; else warn "$msg"; fi
done < <(find "$ROOT/environments" "$ROOT/projects" -maxdepth 2 -name .git -print0 2>/dev/null | sort -z)

echo "== Disk"
avail=$(df -BG --output=avail "$HOME" | tail -1 | tr -dc 0-9)
if [ "$avail" -ge 50 ]; then ok "${avail} GB free in $HOME"; else warn "only ${avail} GB free in $HOME"; fi
docker system df --format 'INFO  docker {{.Type}}: {{.Size}} ({{.Reclaimable}} reclaimable, includes legacy items: do not prune)' 2>/dev/null | sed 's/^/  /'

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: all preservation checks passed"; else echo "RESULT: preservation check FAILED (see FAIL lines)"; fi
exit "$fail"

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
LEGACY_IMAGES="${LEGACY_IMAGES:-}"
LEGACY_CONTAINERS="${LEGACY_CONTAINERS:-}"
MAIN_IMAGES="robotics-humble px4-sitl"                    # the two environments (~/robotics-humble, ~/px4-sitl)
EXTRA_IMAGES=""
ARCHIVE="${ROBOTICS_ARCHIVE:-$HOME/robotics-archive}"

fail=0
ok()   { printf '  OK    %s\n' "$*"; }
warn() { printf '  WARN  %s\n' "$*"; }
bad()  { printf '  FAIL  %s\n' "$*"; fail=1; }

echo "== Kept project environments and frozen checkout (must be unchanged)"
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

echo "== Environment folders"
for e in robotics-humble px4-sitl; do
  if [ -x "$HOME/$e/run.sh" ] && [ -f "$HOME/$e/Dockerfile" ]; then ok "$HOME/$e"; else bad "$HOME/$e missing (run deploy.sh)"; fi
done
echo "== Environment images"
for i in $MAIN_IMAGES $EXTRA_IMAGES; do
  if docker image inspect "$i:latest" >/dev/null 2>&1; then
    ok "$i:latest $(docker image inspect -f '{{.Id}}' "$i:latest" | cut -c8-19)"
  else
    warn "$i:latest not built (scripts/build.sh)"
  fi
done
left=$(docker ps -a --filter label=org.robotics.launcher --format '{{.Names}} ({{.Status}})')
if [ -z "$left" ]; then ok "no robotics-env containers running"; else warn "robotics-env containers present: $left"; fi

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
done < <(find "$ROOT/projects" -maxdepth 2 -name .git -print0 2>/dev/null | sort -z)

echo "== Archives in $ARCHIVE"
while IFS= read -r -d '' s; do
  d=$(dirname "$s")
  if (cd "$d" && sha256sum -c --quiet SHA256SUMS >/dev/null 2>&1); then ok "${d#"$ARCHIVE"/}: $(wc -l < "$s") files, checksums verified"; else bad "${d#"$ARCHIVE"/}: checksum mismatch"; fi
done < <(find "$ARCHIVE" -maxdepth 2 -name SHA256SUMS -print0 2>/dev/null | sort -z)

echo "== Disk"
avail=$(df -BG --output=avail "$HOME" | tail -1 | tr -dc 0-9)
if [ "$avail" -ge 50 ]; then ok "${avail} GB free in $HOME"; else warn "only ${avail} GB free in $HOME"; fi
docker system df --format 'INFO  docker {{.Type}}: {{.Size}} ({{.Reclaimable}} reclaimable, includes non-robotics items: do not prune)' 2>/dev/null | sed 's/^/  /'

echo
if [ "$fail" -eq 0 ]; then echo "RESULT: all preservation checks passed"; else echo "RESULT: preservation check FAILED (see FAIL lines)"; fi
exit "$fail"

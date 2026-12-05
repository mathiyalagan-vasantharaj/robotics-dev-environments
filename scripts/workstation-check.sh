#!/usr/bin/env bash
# shellcheck disable=SC2015  # ok() always succeeds, so "A && ok || bad" is a safe if-else
# Read-only health check of the workstation layout. Exits 1 if a check fails.
#   ~/robotics-humble, ~/px4-sitl   environment folders        ~/robotics        source code (/workspace)
#   ~/PX4-Autopilot                 PX4 source (/px4)          ~/isaacsim        native Isaac Sim
set -uo pipefail
fail=0; ok() { printf '  OK    %s\n' "$1"; }; bad() { printf '  FAIL  %s\n' "$1"; fail=1; }
echo "== Folders"
for e in robotics-humble px4-sitl; do
  if [ -x "$HOME/$e/run.sh" ] && [ -f "$HOME/$e/Dockerfile" ]; then ok "$HOME/$e"; else bad "$HOME/$e missing (run deploy.sh)"; fi
done
[ -d "$HOME/robotics" ] && ok "$HOME/robotics" || bad "$HOME/robotics missing"
[ -f "$HOME/PX4-Autopilot/Makefile" ] && ok "$HOME/PX4-Autopilot ($(git -C "$HOME/PX4-Autopilot" describe --tags 2>/dev/null))" || bad "$HOME/PX4-Autopilot missing"
[ -f "$HOME/isaacsim/VERSION" ] && ok "$HOME/isaacsim ($(cut -d- -f1 "$HOME/isaacsim/VERSION"))" || bad "$HOME/isaacsim missing"
echo "== Docker"
for e in robotics-humble px4-sitl; do
  docker image inspect "$e:latest" >/dev/null 2>&1 && ok "image $e:latest" || bad "image $e:latest missing ($HOME/$e/build.sh)"
  s=$(docker container inspect -f '{{.State.Status}}' "$e" 2>/dev/null) && ok "container $e ($s)" || ok "container $e not created yet (created on first use)"
done
extra=$(docker ps -a --format '{{.Names}} {{.Image}}' | grep -iE 'ros|px4|gazebo|robot|isaac|slam' | grep -vE '^(robotics-humble|px4-sitl) ' || true)
[ -z "$extra" ] && ok "no other robotics containers" || bad "other robotics containers: $extra"
echo "== Commands"
for c in robotics px4 robotics-stop px4-stop; do command -v "$c" >/dev/null && ok "$c" || bad "$c not on PATH (run deploy.sh)"; done
echo "== Git repositories in ~/robotics"
while IFS= read -r -d '' g; do r=$(dirname "$g"); n=$(git -C "$r" status --porcelain | wc -l)
  printf '  %-5s %s (%s uncommitted)\n' INFO "${r#"$HOME"/}" "$n"; done < <(find "$HOME/robotics" -maxdepth 2 -name .git -print0 | sort -z)
echo "== Disk"; df -h --output=avail,pcent "$HOME" | tail -1 | awk '{print "  free " $1 " (" $2 " used)"}'
[ "$fail" = 0 ] && echo "RESULT: OK" || echo "RESULT: FAIL"; exit "$fail"

#!/usr/bin/env bash
# Put the two environment folders where you work with them and install the terminal commands:
#   ~/robotics-humble/  ~/px4-sitl/   (copies of this repository's robotics-humble/ and px4-sitl/)
#   ~/.local/bin/robotics, px4, robotics-stop, px4-stop
# This repository is the versioned source: edit here, commit, then run ./deploy.sh. Files you added yourself in the
# home folders are kept (rsync without --delete); changed files are listed before they are overwritten.
set -euo pipefail
SRC=$(cd "$(dirname "$0")" && pwd)
for env in robotics-humble px4-sitl; do
  dst="$HOME/$env"; mkdir -p "$dst"
  changed=$(rsync -a --dry-run --itemize-changes "$SRC/$env/" "$dst/" | awk '$1 ~ /^>f\./ {print $2}')
  [ -n "$changed" ] && echo "$env: updating $(echo "$changed" | tr '\n' ' ')"
  rsync -a "$SRC/$env/" "$dst/"
  echo "deployed $dst"
done
BIN="$HOME/.local/bin"; mkdir -p "$BIN"
w() { printf '#!/usr/bin/env bash\nexec "%s" %s "$@"\n' "$2" "$3" > "$BIN/$1"; chmod 0755 "$BIN/$1"; }
w robotics      "$HOME/robotics-humble/run.sh" enter
w robotics-stop "$HOME/robotics-humble/run.sh" stop
w px4           "$HOME/px4-sitl/run.sh" enter
w px4-stop      "$HOME/px4-sitl/run.sh" stop
echo "installed robotics, robotics-stop, px4, px4-stop in $BIN"

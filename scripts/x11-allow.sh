#!/usr/bin/env bash
# Grant X11 access to containers running as YOUR user only (narrower than `xhost +local:docker`).
# Undo with: xhost -SI:localuser:$USER
set -euo pipefail
xhost +SI:localuser:"$USER"

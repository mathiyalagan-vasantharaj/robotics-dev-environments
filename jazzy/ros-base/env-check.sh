#!/usr/bin/env bash
# env-check: report what this container provides. Read-only; safe to run anytime.
set -u
echo "user:    $(id -un) (uid $(id -u))"
echo "python:  $(python3 --version 2>&1)"
python3 - <<'PY'
import importlib
for m in ("numpy", "scipy", "mujoco", "pybullet"):
    try:
        mod = importlib.import_module(m)
        print(f"{m:8} {getattr(mod, '__version__', 'installed')}")
    except Exception:
        pass
PY
command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,driver_version --format=csv,noheader || echo "gpu:     not visible (CPU / OSMesa rendering)"
[ -n "${DISPLAY:-}" ] && echo "display: ${DISPLAY}" || echo "display: none (headless)"
[ -n "${ROS_DISTRO:-}" ] && echo "ros:     ${ROS_DISTRO} (domain ${ROS_DOMAIN_ID:-0})"
exit 0

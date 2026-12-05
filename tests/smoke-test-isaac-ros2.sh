#!/usr/bin/env bash
# Native Isaac Sim 5.1 <-> robotics-humble ROS 2 check. Starts Isaac Sim headless with its bundled ROS 2 Humble
# bridge libraries (no system ROS on the host), publishes /clock, and reads it from a throw-away robotics-humble
# container on the same ROS_DOMAIN_ID with ROS_LOCALHOST_ONLY=1 (host network + host IPC).
# Usage: tests/smoke-test-isaac-ros2.sh [isaac sim dir]   (default ~/robotics/simulators/isaac-sim-5.1)
# GPU: uses the NVIDIA GPU for ~1-2 minutes; do not run with Gazebo GUI, training or another Isaac Sim instance.
set -euo pipefail
ISAAC=$(readlink -f "${1:-$HOME/robotics/simulators/isaac-sim-5.1}")
HERE=$(cd "$(dirname "$0")" && pwd)
C=robotics-humble-isaac-test LOG=$(mktemp)
cleanup() { docker stop -t 2 "$C" >/dev/null 2>&1 || true; if [ -n "${PID:-}" ]; then kill "$PID" 2>/dev/null || true; fi; }
trap cleanup EXIT

export ROS_DISTRO=humble RMW_IMPLEMENTATION=rmw_fastrtps_cpp ROS_DOMAIN_ID=43 ROS_LOCALHOST_ONLY=1
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$ISAAC/exts/isaacsim.ros2.bridge/humble/lib"
export ISAAC_TEST_SECONDS=${ISAAC_TEST_SECONDS:-90}
echo "== Isaac Sim $(cut -d- -f1 "$ISAAC/VERSION") headless, ROS 2 bridge (internal Humble libs), domain $ROS_DOMAIN_ID"
"$ISAAC/python.sh" "$HERE/isaac-sim-ros2-clock.py" > "$LOG" 2>&1 &
PID=$!
for _ in $(seq 1 120); do grep -q "publishing /clock" "$LOG" && break; kill -0 "$PID" 2>/dev/null || break; sleep 2; done
grep -q "publishing /clock" "$LOG" || { echo "FAIL Isaac Sim did not start"; tail -30 "$LOG"; exit 1; }
grep "\[isaac-ros2-test\]" "$LOG" | sed 's/^/  /'
nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader | sed 's/^/  GPU memory while running: /'

docker run --rm -d --init --network host --ipc host --user "$(id -u):$(id -g)" --name "$C" \
  -e ROS_DOMAIN_ID=43 -e ROS_LOCALHOST_ONLY=1 robotics-humble:latest sleep 120 >/dev/null
docker exec "$C" bash -c 'source /opt/ros/humble/setup.bash
  timeout 30 ros2 topic echo --once /clock rosgraph_msgs/msg/Clock > /tmp/clock.txt 2>&1 \
    && echo "  /clock: $(tr -s " \n" " " < /tmp/clock.txt)" \
    && echo "PASS robotics-humble received /clock from native Isaac Sim" \
    || { echo "FAIL no /clock from Isaac Sim"; timeout 15 ros2 topic list --no-daemon; exit 1; }'
wait "$PID" || true
grep "done:" "$LOG" | sed 's/^/  /'
rm -f "$LOG"
echo "ISAAC SIM ROS 2 SMOKE TEST PASSED"

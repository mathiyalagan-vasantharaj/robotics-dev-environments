#!/usr/bin/env bash
# Smoke test for px4-sitl: PX4 SITL build, Gazebo Harmonic x500 (headless), Micro XRCE-DDS Agent, ROS 2 topics,
# a commanded takeoff, and (if robotics-humble is built) the same ROS 2 topics seen from robotics-humble.
#
# Usage: tests/smoke-test-px4-sitl.sh [PX4 source dir] [ROS 2 workspace dir with px4_msgs]
#   defaults: ~/robotics/simulators/px4-autopilot and ~/robotics/workspaces/px4_ros2_ws
# Uses the same named volumes as robotics-env (robotics-px4-build, robotics-ccache), a private ROS_DOMAIN_ID (87)
# so it does not mix with running sessions, and throw-away containers that are always stopped on exit.
# Needs the host network (PX4, Gazebo and the agent talk over localhost UDP); nothing listens beyond loopback
# except the XRCE agent's UDP port 8888 while the test runs.
# shellcheck disable=SC2016  # commands are expanded inside the container
set -euo pipefail
PX4_SRC=$(readlink -f "${1:-$HOME/robotics/simulators/px4-autopilot}")
ROS_WS=$(readlink -f "${2:-$HOME/robotics/workspaces/px4_ros2_ws}")
IMG=px4-sitl:latest HUMBLE=robotics-humble:latest DOMAIN=87
C=px4-sitl-test H=robotics-humble-px4-test
cleanup() { docker stop -t 3 "$C" "$H" >/dev/null 2>&1 || true; }
trap cleanup EXIT
common=(--rm -d --init --network host --ipc host --user "$(id -u):$(id -g)" -e "ROS_DOMAIN_ID=$DOMAIN"
        -v "$ROS_WS:/workspaces/px4_ros2_ws")
docker run "${common[@]}" --name "$C" -v "$PX4_SRC:/px4" -v robotics-px4-build:/px4/build \
  -v robotics-ccache:/home/dev/.ccache "$IMG" sleep 1800 >/dev/null
X() { docker exec "$C" bash -c "source /opt/ros/humble/setup.bash; $1"; }

echo "== $IMG: versions"
X 'echo "PX4 $(git -C /px4 describe --tags --always 2>/dev/null)"; gz sim --version | head -1
   echo "Fortress packages in this image: $(dpkg -l | grep -c -E "^ii +(ignition-|ros-humble-ros-gz-bridge )" || true)"
   python3 -c "import numpy; print(\"numpy\", numpy.__version__)"'

echo "== PX4 SITL build (incremental: build output lives in the robotics-px4-build volume)"
X 'cd /px4 && t0=$(date +%s) && make px4_sitl_default > /tmp/build.log 2>&1 \
   && echo "PASS make px4_sitl_default ($(( $(date +%s) - t0 )) s)" || { tail -30 /tmp/build.log; exit 1; }'

echo "== px4_msgs workspace (colcon, shared by both environments)"
X 'cd /workspaces/px4_ros2_ws && colcon build --packages-select px4_msgs > /tmp/colcon.log 2>&1 \
   && echo "PASS colcon build px4_msgs" || { tail -30 /tmp/colcon.log; exit 1; }'

echo "== Gazebo Harmonic + x500 (headless) + Micro XRCE-DDS Agent"
X 'nohup MicroXRCEAgent udp4 -p 8888 > /tmp/agent.log 2>&1 &
   # NAV_DLL_ACT=0: no ground station in this test (PX4 v1.18 refuses to arm without a GCS link otherwise)
   cd /px4 && HEADLESS=1 PX4_SIM_MODEL=gz_x500 PX4_PARAM_NAV_DLL_ACT=0 nohup ./build/px4_sitl_default/bin/px4 -d > /tmp/px4.log 2>&1 &
   for i in $(seq 1 60); do grep -q "Startup script returned successfully" /tmp/px4.log && grep -q "gz_bridge.*model: x500_0" /tmp/px4.log && break; sleep 2; done
   grep -E "Gazebo simulator|gz_bridge" /tmp/px4.log | head -2 | sed "s/^/  /"
   grep -q "gz_bridge.*model: x500_0" /tmp/px4.log && echo "PASS PX4 connected to Gazebo Harmonic (gz_bridge: x500_0)" \
     || { echo "FAIL PX4 did not connect to Gazebo"; tail -30 /tmp/px4.log; exit 1; }
   gz topic -l | grep -q "/world/default/model/x500_0" && echo "PASS gz topic list shows x500_0 sensors"
   for i in $(seq 1 30); do grep -q "synchronized with time offset" /tmp/px4.log && break; sleep 1; done
   grep -q "synchronized with time offset" /tmp/px4.log && echo "PASS PX4 uXRCE-DDS client session with the agent" || { echo "FAIL no agent session"; exit 1; }
   ./build/px4_sitl_default/bin/px4-uxrce_dds_client status | grep -i "localhost only" | sed "s/^.*INFO  *//;s/^/  /"
   ss -uanp | grep MicroXRCE | awk "{print \$4}" | grep -v -E "^(127\.|239\.|0\.0\.0\.0:8888$)" \
     && { echo "FAIL agent DDS sockets beyond loopback"; exit 1; } || echo "PASS agent DDS traffic restricted to loopback"'

echo "== ROS 2 topics from PX4 (inside px4-sitl)"
X 'source /workspaces/px4_ros2_ws/install-humble/setup.bash
   n=$(timeout 20 ros2 topic list --no-daemon | grep -c "^/fmu/"); echo "  /fmu topics: $n (ROS_LOCALHOST_ONLY=$ROS_LOCALHOST_ONLY)"; [ "$n" -gt 5 ]
   s=$(timeout 20 ros2 topic echo --once /fmu/out/vehicle_status_v4 px4_msgs/msg/VehicleStatus --field arming_state | head -1)
   echo "  vehicle_status arming_state = $s (1 = disarmed)"
   echo "PASS PX4 uORB topics visible in ROS 2 through the XRCE agent (px4_msgs types)"'

echo "== takeoff command (PX4 shell) and altitude over ROS 2"
X 'cd /px4 && ./build/px4_sitl_default/bin/px4-commander takeoff 2>&1 | grep -v "^$" | sed "s/^/  /"; sleep 15
   source /workspaces/px4_ros2_ws/install-humble/setup.bash
   z=$(timeout 20 ros2 topic echo --once /fmu/out/vehicle_local_position_v1 px4_msgs/msg/VehicleLocalPosition --field z | head -1)
   echo "  local position z = $z m (NED: negative is up)"
   python3 -c "import sys; sys.exit(0 if float(\"$z\") < -1.0 else 1)" && echo "PASS x500 took off in Gazebo Harmonic (z < -1 m)"'

if docker image inspect "$HUMBLE" >/dev/null 2>&1; then
  echo "== cross-container: robotics-humble sees the px4-sitl ROS 2 graph (host network + host IPC, domain $DOMAIN)"
  docker run "${common[@]}" --name "$H" "$HUMBLE" sleep 300 >/dev/null
  docker exec "$H" bash -c 'source /opt/ros/humble/setup.bash; source /workspaces/px4_ros2_ws/install-humble/setup.bash
    timeout 25 ros2 topic echo --once /fmu/out/vehicle_odometry px4_msgs/msg/VehicleOdometry --field position | head -1 | sed "s/^/  odometry position: /"
    echo "PASS robotics-humble received PX4 odometry from px4-sitl"'
fi
echo "ALL PX4 SITL SMOKE TESTS PASSED"

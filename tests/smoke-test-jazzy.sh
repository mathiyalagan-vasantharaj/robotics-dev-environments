#!/usr/bin/env bash
# Smoke tests for the Jazzy images. Throw-away containers (no network, no host mounts),
# always stopped and removed on exit. Every step has a timeout.
# shellcheck disable=SC2016  # commands are expanded inside the container
set -euo pipefail
C=""
cleanup() { if [ -n "$C" ]; then docker stop -t 3 "$C" >/dev/null 2>&1 || true; fi; }
trap cleanup EXIT
start() { C=$1; docker run -d --rm --network none --name "$1" "$2" sleep 600 >/dev/null; }
X() { docker exec "$C" bash -c "source /opt/ros/jazzy/setup.bash; $1"; }

echo "== robotics-ros-jazzy-base"
start robotics-ros-jazzy-test robotics-ros-jazzy-base:latest
X 'env-check'
X 'for p in moveit_ros_move_group controller_manager joint_trajectory_controller ur_description ur_moveit_config cv_bridge; do
     ros2 pkg prefix "$p" >/dev/null || { echo "FAIL missing $p"; exit 1; }; done; echo "PASS packages present"'
X 'xacro "$(ros2 pkg prefix ur_description)/share/ur_description/urdf/ur.urdf.xacro" ur_type:=ur5 name:=ur5 > /tmp/ur5.urdf
   n=$(grep -c "type=\"revolute\"" /tmp/ur5.urdf); [ "$n" = 6 ] && echo "PASS UR5 URDF generated: $n revolute joints" || { echo "FAIL joints=$n"; exit 1; }'
X 'timeout 30 python3 - <<PY
import rclpy, time
from std_msgs.msg import String
rclpy.init(); n = rclpy.create_node("smoke"); got = []
n.create_subscription(String, "/smoke", lambda m: got.append(m.data), 10)
pub = n.create_publisher(String, "/smoke", 10)
t0 = time.time()
while not got and time.time() - t0 < 20:
    pub.publish(String(data="hello")); rclpy.spin_once(n, timeout_sec=0.2)
assert got, "no message received"
import os; print("PASS ROS 2 pub/sub on domain", os.environ.get("ROS_DOMAIN_ID"))
PY'
cleanup; C=""

echo "== robotics-ros-jazzy-gazebo"
start robotics-gazebo-test robotics-ros-jazzy-gazebo:latest
X 'echo "gz-sim $(gz sim --versions)"; timeout 60 gz sim -s -r --iterations 2000 empty.sdf >/dev/null 2>&1 && echo "PASS gz sim headless: 2000 iterations"'
X 'ros2 launch ur_simulation_gz ur_sim_control.launch.py ur_type:=ur5 gazebo_gui:=false launch_rviz:=false > /tmp/launch.log 2>&1 &'
X 'for i in $(seq 1 45); do timeout 10 ros2 control list_controllers 2>/dev/null | grep -q "scaled_joint_trajectory_controller.*active" && break; sleep 2; done
   timeout 10 ros2 control list_controllers | sed "s/^/  /"
   timeout 10 ros2 control list_controllers | grep -q "scaled_joint_trajectory_controller.*active" && echo "PASS UR5 controllers active in Gazebo"'
X 'timeout 60 python3 - <<PY
import rclpy, time
from sensor_msgs.msg import JointState
from trajectory_msgs.msg import JointTrajectory, JointTrajectoryPoint
from builtin_interfaces.msg import Duration
names = ["shoulder_pan_joint","shoulder_lift_joint","elbow_joint","wrist_1_joint","wrist_2_joint","wrist_3_joint"]
target = [0.5, -1.2, 1.0, -1.4, -1.57, 0.3]
rclpy.init(); n = rclpy.create_node("ur5_smoke"); last = {}
n.create_subscription(JointState, "/joint_states", lambda m: last.update(zip(m.name, m.position)), 10)
pub = n.create_publisher(JointTrajectory, "/scaled_joint_trajectory_controller/joint_trajectory", 10)
t0 = time.time()
while (len(last) < 6 or pub.get_subscription_count() == 0) and time.time() - t0 < 20: rclpy.spin_once(n, timeout_sec=0.1)
start = [round(last[k], 3) for k in names]
msg = JointTrajectory(joint_names=names, points=[JointTrajectoryPoint(positions=target, time_from_start=Duration(sec=3))])
pub.publish(msg)
t0 = time.time()
while time.time() - t0 < 8: rclpy.spin_once(n, timeout_sec=0.1)
err = max(abs(last[k] - v) for k, v in zip(names, target))
print(f"  start {start}\n  final {[round(last[k], 3) for k in names]}\n  target {target}")
assert err < 0.01, f"max error {err}"
print(f"PASS UR5 trajectory executed in Gazebo: max final error {err:.5f} rad")
PY'
cleanup; C=""
echo "ALL JAZZY SMOKE TESTS PASSED"

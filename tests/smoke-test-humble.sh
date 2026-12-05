#!/usr/bin/env bash
# Smoke tests for the NEW Humble images (robotics-ros-humble-*; legacy images are not used). Throw-away containers (no network, no host mounts),
# always stopped and removed on exit. Every step has a timeout.
# shellcheck disable=SC2016  # commands are expanded inside the container
set -euo pipefail
C=""
cleanup() { if [ -n "$C" ]; then docker stop -t 3 "$C" >/dev/null 2>&1 || true; fi; }
trap cleanup EXIT
start() { C=$1; docker run -d --rm --network none --name "$1" "$2" sleep 600 >/dev/null; }
X() { docker exec "$C" bash -c "source /opt/ros/humble/setup.bash; $1"; }

echo "== robotics-ros-humble-base"
start robotics-ros-humble-test robotics-ros-humble-base:latest
X 'env-check'
X 'for p in moveit_ros_move_group controller_manager joint_trajectory_controller ur_description ur_moveit_config cv_bridge; do
     ros2 pkg prefix "$p" >/dev/null 2>&1 || { echo "FAIL missing $p"; exit 1; }; done; echo "PASS packages present"'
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

echo "== robotics-ros-humble-gazebo"
start robotics-gazebo-humble-test robotics-ros-humble-gazebo:latest
X 'echo "Gazebo Fortress $(ign gazebo --versions)"; timeout 60 ign gazebo -s -r --iterations 2000 empty.sdf >/dev/null 2>&1 && echo "PASS ign gazebo (Fortress) headless: 2000 iterations"'
X 'ros2 launch ur_simulation_gz ur_sim_control.launch.py ur_type:=ur5 gazebo_gui:=false launch_rviz:=false > /tmp/launch.log 2>&1 &'
X 'for i in $(seq 1 45); do timeout 10 ros2 control list_controllers 2>/dev/null | grep -qE "(scaled_)?joint_trajectory_controller.*active" && break; sleep 2; done
   timeout 10 ros2 control list_controllers | sed "s/^/  /"
   timeout 10 ros2 control list_controllers | grep -qE "(scaled_)?joint_trajectory_controller.*active" && echo "PASS UR5 controllers active in Gazebo Fortress"'
CTRL=$(X "timeout 10 ros2 control list_controllers" | sed "s/\x1b\[[0-9;]*m//g" | grep -oE "^(scaled_)?joint_trajectory_controller" | head -1)
echo "  using $CTRL"
X 'timeout 60 python3 - <<PY
import rclpy, time
from sensor_msgs.msg import JointState
from trajectory_msgs.msg import JointTrajectory, JointTrajectoryPoint
from builtin_interfaces.msg import Duration
names = ["shoulder_pan_joint","shoulder_lift_joint","elbow_joint","wrist_1_joint","wrist_2_joint","wrist_3_joint"]
target = [0.5, -1.2, 1.0, -1.4, -1.57, 0.3]
rclpy.init(); n = rclpy.create_node("ur5_smoke"); last = {}
n.create_subscription(JointState, "/joint_states", lambda m: last.update(zip(m.name, m.position)), 10)
pub = n.create_publisher(JointTrajectory, "/'"$CTRL"'/joint_trajectory", 10)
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
print(f"PASS UR5 trajectory executed in Gazebo Fortress: max final error {err:.5f} rad")
PY'
cleanup; C=""

echo "== robotics-ros-humble-nav"
start robotics-ros-humble-nav-test robotics-ros-humble-nav:latest
X 'for p in nav2_bringup slam_toolbox cartographer_ros robot_localization turtlebot3_gazebo gazebo_ros; do
     ros2 pkg prefix "$p" >/dev/null 2>&1 || { echo "FAIL missing $p"; exit 1; }; done; echo "PASS packages present (Nav2, SLAM, Cartographer, TurtleBot3, gazebo_ros)"'
X 'export GAZEBO_MODEL_DATABASE_URI=""; . /usr/share/gazebo/setup.sh
   (timeout 60 ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py > /tmp/tb3.log 2>&1 &)
   timeout 50 ros2 topic echo --once /odom nav_msgs/msg/Odometry > /tmp/odom.txt 2>&1 \
     && echo "PASS TurtleBot3 simulated in Gazebo Classic (headless): /odom received" \
     || { echo "FAIL no /odom"; tail -20 /tmp/tb3.log; exit 1; }'
cleanup; C=""
echo "ALL HUMBLE SMOKE TESTS PASSED"

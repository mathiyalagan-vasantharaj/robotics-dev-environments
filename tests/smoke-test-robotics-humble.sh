#!/usr/bin/env bash
# Smoke tests for robotics-humble (ROS 2 Humble, Gazebo Fortress/Classic, MoveIt 2/UR, Nav2/SLAM, TurtleBot3,
# MuJoCo, PyBullet, PyTorch).
# Throw-away containers (no network, no host mounts), always stopped and removed on exit. Every step has a timeout.
# Usage: tests/smoke-test-ros-humble.sh [image]   (default robotics-humble:latest)
# shellcheck disable=SC2016  # commands are expanded inside the container
set -euo pipefail
IMG="${1:-robotics-humble:latest}"
C=""
cleanup() { if [ -n "$C" ]; then docker stop -t 3 "$C" >/dev/null 2>&1 || true; fi; }
trap cleanup EXIT
start() { C=$1; docker run -d --rm --network none --name "$1" "$2" sleep 600 >/dev/null; }
X() { docker exec "$C" bash -c "source /opt/ros/humble/setup.bash; $1"; }

echo "== $IMG: ROS 2 core"
start robotics-ros-humble-test "$IMG"
X 'env-check'
X 'for p in rviz2 rqt_gui moveit_ros_move_group controller_manager joint_trajectory_controller ur_description ur_moveit_config ur_robot_driver cv_bridge teleop_twist_keyboard; do
     ros2 pkg prefix "$p" >/dev/null 2>&1 || { echo "FAIL missing $p"; exit 1; }; done; echo "PASS packages present"'
X 'command -v colcon rosdep vcs gdb >/dev/null && sudo -n true && echo "PASS colcon, rosdep, vcstool, gdb, sudo"'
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
echo "== $IMG: MuJoCo, PyBullet, PyTorch next to ROS 2 (one Python 3.10, numpy pinned for the apt packages)"
X 'timeout 120 python3 - <<PY
import numpy, scipy, rclpy, cv_bridge, cv2, mujoco, pybullet as p, pybullet_data, gymnasium
assert numpy.__version__ == "1.21.5", numpy.__version__
xml = """<mujoco><worldbody><geom type="plane" size="1 1 .1"/>
<body pos="0 0 1"><freejoint/><geom type="box" size=".1 .1 .1" mass="1"/></body></worldbody></mujoco>"""
m = mujoco.MjModel.from_xml_string(xml); d = mujoco.MjData(m)
for _ in range(2000): mujoco.mj_step(m, d)
assert abs(d.qpos[2] - 0.1) < 1e-3, d.qpos[2]
r = mujoco.Renderer(m, 64, 64); r.update_scene(d); img = r.render()
print(f"PASS MuJoCo {mujoco.__version__}: box rests at z = {d.qpos[2]:.3f} m, EGL offscreen render {img.shape}")
p.connect(p.DIRECT); p.setAdditionalSearchPath(pybullet_data.getDataPath()); p.setGravity(0, 0, -9.81)
p.loadURDF("plane.urdf"); kuka = p.loadURDF("kuka_iiwa/model.urdf", useFixedBase=True)
for j in range(7): p.setJointMotorControl2(kuka, j, p.POSITION_CONTROL, targetPosition=0.3)
for _ in range(1000): p.stepSimulation()
err = max(abs(p.getJointState(kuka, j)[0] - 0.3) for j in range(7))
assert err < 1e-3, err
print(f"PASS PyBullet: KUKA iiwa joints reach target (max error {err:.5f} rad)")
env = gymnasium.make("CartPole-v1"); env.reset(seed=0); env.step(0)
print(f"PASS rclpy, cv_bridge, OpenCV {cv2.__version__}, SciPy {scipy.__version__}, Gymnasium {gymnasium.__version__} import together; numpy {numpy.__version__}")
try:
    import torch, stable_baselines3
    x = torch.randn(64, 64); assert torch.allclose(x @ torch.eye(64), x)
    print(f"PASS PyTorch {torch.__version__} (CUDA build {torch.version.cuda}, GPU visible: {torch.cuda.is_available()}), SB3 {stable_baselines3.__version__}")
except ImportError:
    print("SKIP PyTorch (image built with TORCH_VARIANT=none)")
PY'
X 'cd /tmp && mkdir -p ws/src && cd ws && ros2 pkg create --build-type ament_python --dependencies rclpy -- demo_py >/dev/null && mv demo_py src/ \
   && colcon build > /tmp/colcon.log 2>&1 && test -d install-humble/demo_py && echo "PASS colcon build (ament_python, setuptools pinned) into install-humble" || { tail -20 /tmp/colcon.log; exit 1; }'

echo "== $IMG: Gazebo Fortress + UR5 (ros_gz, ign_ros2_control)"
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

echo "== $IMG: TurtleBot3, Gazebo Classic, Nav2, SLAM"
start robotics-ros-humble-nav-test "$IMG"
X 'for p in nav2_bringup slam_toolbox cartographer_ros robot_localization turtlebot3_gazebo gazebo_ros; do
     ros2 pkg prefix "$p" >/dev/null 2>&1 || { echo "FAIL missing $p"; exit 1; }; done; echo "PASS packages present (Nav2, SLAM, Cartographer, TurtleBot3, gazebo_ros)"'
X 'export GAZEBO_MODEL_DATABASE_URI=""; . /usr/share/gazebo/setup.sh
   (timeout 60 ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py > /tmp/tb3.log 2>&1 &)
   timeout 50 ros2 topic echo --once /odom nav_msgs/msg/Odometry > /tmp/odom.txt 2>&1 \
     && echo "PASS TurtleBot3 simulated in Gazebo Classic (headless): /odom received" \
     || { echo "FAIL no /odom"; tail -20 /tmp/tb3.log; exit 1; }
   (timeout 45 ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true > /tmp/slam.log 2>&1 &)
   timeout 40 ros2 topic echo --once /map nav_msgs/msg/OccupancyGrid --field info > /tmp/map.txt 2>&1 \
     && echo "PASS SLAM Toolbox built a map from the simulated TurtleBot3 LiDAR: $(grep -E "width|height" /tmp/map.txt | tr -s " \n" " ")" \
     || { echo "FAIL no /map"; tail -20 /tmp/slam.log; exit 1; }'
cleanup; C=""
echo "ALL ROBOTICS-HUMBLE SMOKE TESTS PASSED ($IMG)"

# Compatibility matrix (verified 2026-12-05 on the reference machine)

| Component | robotics-humble | px4-sitl | Native host | Source of the requirement |
|---|---|---|---|---|
| OS | Ubuntu 22.04 (`ros:humble`) | Ubuntu 22.04 (`ros:humble`) | Ubuntu 22.04 | ROS 2 Humble tier-1 platform |
| ROS 2 | Humble desktop | Humble ros-base | none (Isaac Sim bundles Humble libs) | user decision: Humble only, no Jazzy |
| Python | 3.10 | 3.10 | Isaac Sim: own 3.11 | Ubuntu 22.04 |
| numpy | 1.21.5 (pinned) | 1.26.x (`<2`) | — | Humble's compiled modules need numpy 1.x; apt SciPy 1.8 needs <1.25 |
| setuptools | 59.6 (`<80`) | `<80` | — | colcon-core |
| Gazebo | Fortress 6.18 (`ros_gz`, `ign_ros2_control`) + Classic 11 (`gazebo_ros`) | Harmonic 8.15 (`gz-harmonic`) + `ros-humble-ros-gzharmonic-bridge` | — | Fortress is Humble's paired release; PX4 v1.18 docs: Harmonic on 22.04; the two bridges conflict at package level |
| PX4 | — | v1.18.0 (host source mounted) | v1.18.0 source | `~/PX4-Autopilot` (`git describe`) |
| Micro XRCE-DDS Agent | — | v2.4.2 on Fast DDS 2.6 / Fast CDR 1.0 (ROS Humble's) | v3.0.1 in `~/Micro-XRCE-DDS-Agent` (not used with Humble) | PX4 v1.18 `docs/en/middleware/uxrce_dds.md`: Humble → Fast DDS 2.6.x, Agent 2.4.2, DDS v3 off |
| px4_msgs | `~/robotics/workspaces/px4_ros2_ws` | same | — | branch `release/1.18`, synced from host `msg/` |
| Fast DDS | 2.6 | 2.6 | Isaac Sim bridge 2.6.10 | same major/minor → UDP and shared memory interoperate |
| MuJoCo | 3.17.0 | — | — | cp310 wheel available |
| PyBullet | 3.2.7 | — | — | |
| PyTorch | 2.14.1 + CUDA 12.6 wheels | — | Isaac Sim's own | driver ≥ 560 required; host driver 580 |
| Gymnasium / SB3 | 1.3 / 2.9 | — | — | resolved under the numpy pin |
| OpenCV | 4.5.4 (apt, shared with cv_bridge) | 4.5 (apt) | — | no pip OpenCV, to avoid two copies |
| UR5 | `ur_description`, `ur_moveit_config`, `ur_robot_driver`, `ur_simulation_gz` | — | — | Humble binaries |
| TurtleBot3 | binaries (+ `workspaces/turtlebot3.repos` for source) | — | — | ROBOTIS `humble` branches |
| Isaac Sim | — | — | 5.1.0 | NVIDIA driver 580, RTX 4050 6 GB |

## Tested
| Check | Result |
|---|---|
| robotics-humble smoke suite (`tests/smoke-test-robotics-humble.sh`) | PASS: packages, pub/sub, MuJoCo sim + EGL render, PyBullet KUKA, imports with numpy 1.21.5, PyTorch, colcon ament_python build, Fortress UR5 trajectory (error 0.00000 rad), TurtleBot3 /odom in Classic, SLAM Toolbox /map |
| px4-sitl smoke suite (`tests/smoke-test-px4-sitl.sh`) | PASS: SITL build, px4_msgs colcon build, PX4↔Gazebo Harmonic (x500_0), agent session loopback-only, 69 `/fmu` topics, takeoff to z ≈ −2.5 m, robotics-humble receives `/fmu/out/vehicle_odometry` |
| PX4 SITL clean build (empty volume) | PASS, 43 s; host checkout unchanged (git status hash identical) |
| Isaac Sim → robotics-humble (`tests/smoke-test-isaac-ros2.sh`) | PASS: `/clock` received; 1.8 GB VRAM |
| GUI (X11, Mesa on the integrated GPU) | RViz2 (OpenGL 4.6), Gazebo Fortress, Gazebo Harmonic, Gazebo Classic windows open |
| CUDA in robotics-humble without the NVIDIA Container Toolkit (`--gpu`) | PASS: `torch.cuda.is_available()`, matmul on the RTX 4050 |
| Short commands `robotics`, `px4`, `robotics-stop`, `px4-stop` | create/start/enter/stop both persistent containers: PASS |
| Not tested | OpenGL on the NVIDIA GPU in containers (needs the toolkit), MoveIt planning pipeline, Nav2 navigation run, real hardware |

# Jazzy environment

ROS 2 **Jazzy** + Gazebo **Harmonic** (official pairing, both supported until 2029-05), Ubuntu 24.04 base images. **Built and smoke-tested** on the reference development machine (2026-12-04): `../../tests/smoke-test-jazzy.sh`.

| Image | Dockerfile | Contents |
|---|---|---|
| `robotics-ros-jazzy-base` | [`ros-base/`](ros-base/) | ROS 2 Jazzy, MoveIt 2, ros2_control, UR description / MoveIt config, cv_bridge; Nav2 / SLAM with `--build-arg WITH_NAV=1` |
| `robotics-ros-jazzy-gazebo` | [`gazebo/`](gazebo/) | + Gazebo Harmonic (`ros_gz`), `gz_ros2_control`, `ur_simulation_gz` |

Rules: `ROS_DOMAIN_ID=42`, `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`, containers run as the host user, not privileged. Names follow [`docs/naming-convention.md`](../../docs/naming-convention.md).

Build: `../../scripts/build-jazzy.sh` (≈ 3 GB download; images 3.1 GB and 4.0 GB, layers shared). `WITH_NAV=1` adds Nav2 / SLAM.

Tested: ROS 2 packages present, UR5 URDF generation, ROS 2 pub/sub on domain 42, Gazebo Harmonic (gz-sim 8.15.0) headless, UR5 in Gazebo with `ros2_control` (`ur_simulation_gz`) executing a joint trajectory (final error < 1e-5 rad).

GPU rendering and the Gazebo GUI need the NVIDIA Container Toolkit and X11 (`scripts/x11-allow.sh`); not yet tested.

## Use by the UR5 benchmark

`robotics-ros-jazzy-gazebo` also runs the benchmark's Gazebo adapter directly through the gz-sim Python bindings (`gz.sim8`, no ROS in the loop). Its system `pytest` must run with `PYTEST_DISABLE_PLUGIN_AUTOLOAD=1`, because ROS's `launch_testing` plugin breaks plain test collection. See the benchmark README.

# Jazzy environment

ROS 2 **Jazzy** + Gazebo **Harmonic** (official pairing, both supported until 2029-05), Ubuntu 24.04 base images. **Draft Dockerfiles: not yet built or validated.**

| Image | Dockerfile | Contents |
|---|---|---|
| `robotics-ros-jazzy-base` | [`ros-base/`](ros-base/) | ROS 2 Jazzy, MoveIt 2, ros2_control, UR description / MoveIt config, cv_bridge; Nav2 / SLAM with `--build-arg WITH_NAV=1` |
| `robotics-ros-jazzy-gazebo` | [`gazebo/`](gazebo/) | + Gazebo Harmonic (`ros_gz`), `gz_ros2_control`, `ur_simulation_gz` |

Rules: `ROS_DOMAIN_ID=42`, `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`, containers run as the host user, not privileged. Names follow [`docs/naming-convention.md`](../../docs/naming-convention.md).

Before building: the images need several GB of downloads, and GPU rendering needs the NVIDIA Container Toolkit on the host.

# Jazzy environment (planned)

ROS 2 **Jazzy** + Gazebo **Harmonic** (official pairing, both supported until 2029-05), Ubuntu 24.04 base images. **Planned, not yet built or validated.**

Planned images (see [`docs/docker-design.md`](../../docs/docker-design.md)):

- `robotics-ros2-base`: ROS 2 Jazzy, ros2_control, MoveIt 2, UR description / MoveIt config, non-root user
- `robotics-gazebo`: + Gazebo Harmonic (`ros_gz`), `gz_ros2_control`, `ur_simulation_gz`

Rules: `ROS_DOMAIN_ID=42`, `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`, containers run as the host user, not privileged. Nothing here is built yet.

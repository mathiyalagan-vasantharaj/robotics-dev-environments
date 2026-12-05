# ~/px4-sitl: PX4 drone simulation environment

Docker image `px4-sitl:latest`, container `px4-sitl` (Docker stores both; this folder only holds what builds and runs
them). PX4 v1.18 SITL toolchain, Gazebo Harmonic 8 (x500), ROS 2 Humble, ros_gz bridge for Harmonic, Micro XRCE-DDS
Agent v2.4.2. No Gazebo Fortress here, so it cannot conflict with robotics-humble.

| Command | |
|---|---|
| `px4` (= `./run.sh`) | start the container if needed and open a shell in `/px4` (= `~/PX4-Autopilot`) |
| `px4-stop` (= `./run.sh stop`) | stop it (container kept) |
| `./build.sh`, then `./run.sh recreate` | rebuild the image and use it |

Typical session (two `px4` terminals):
```bash
MicroXRCEAgent udp4 -p 8888                 # terminal 1
make px4_sitl gz_x500                       # terminal 2 (HEADLESS=1 for no Gazebo window)
```
Then in `robotics` (or `px4`): `source /workspace/px4_ros2_ws/install-humble/setup.bash; ros2 topic list | grep fmu`.
Container builds go to the Docker volume `robotics-px4-build`; `~/PX4-Autopilot/build` is never written.
Source of these files: `~/robotics/projects/robotics-dev-environments` (edit there, then `./deploy.sh`).

# ~/px4-sitl: PX4 drone simulation environment

Docker image `px4-sitl:latest`, container `px4-sitl` (Docker stores both; this folder only holds what builds and runs
them). PX4 v1.18 SITL toolchain, Gazebo Harmonic 8 (x500), ROS 2 Humble, ros_gz bridge for Harmonic, Micro XRCE-DDS
Agent v2.4.2. No Gazebo Fortress here, so it cannot conflict with robotics-humble.

| Command | |
|---|---|
| `px4` (= `./run.sh`) | start the container if needed and open a shell in `/px4` (= `~/PX4-Autopilot`) |
| `px4-stop` (= `./run.sh stop`) | stop it (container kept) |
| `./build.sh`, then `./run.sh recreate` | rebuild the image and use it |

Start PX4 SITL inside the container with `px4-sim` (starts the Micro XRCE-DDS Agent too; Ctrl+C stops both):
```bash
px4-sim                     # x500 quadrotor in Gazebo Harmonic (first run builds PX4, a few minutes)
px4-sim --headless          # no Gazebo window
px4-sim gz_x500_depth       # another vehicle
```
`px4-sim` runs `make px4_sitl gz_x500` in `/px4` (= `~/PX4-Autopilot`); there is no `px4` command inside the
container (`px4` on the host enters it). Then in `robotics`:
`source /workspace/px4_ros2_ws/install-humble/setup.bash; ros2 topic list | grep fmu`.
Container builds go to the Docker volume `robotics-px4-build`; `~/PX4-Autopilot/build` is never written.
Source of these files: `~/robotics/robotics-dev-environments` (edit there, then `./deploy.sh`).

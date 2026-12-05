# Installation, daily use and maintenance

## 1. Host prerequisites (once)
- Ubuntu 22.04, NVIDIA driver >= 560 (`nvidia-smi`), Docker Engine (user in group `docker`), Git, rsync.
- Optional, needs sudo: NVIDIA Container Toolkit (OpenGL on the NVIDIA GPU in containers, [gpu-and-gui.md](gpu-and-gui.md));
  `docker-compose-v2` only if you prefer the `compose.yml` files over `run.sh`.
- PX4 source: `git clone --recursive -b v1.18.0 https://github.com/PX4/PX4-Autopilot.git ~/PX4-Autopilot`.
- Isaac Sim 5.1 (optional): NVIDIA's standalone package unpacked to `~/isaacsim`.

## 2. Install and build
```bash
git clone https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments.git ~/robotics/projects/robotics-dev-environments
~/robotics/projects/robotics-dev-environments/deploy.sh     # -> ~/robotics-humble, ~/px4-sitl, commands in ~/.local/bin
~/robotics-humble/build.sh                                 # ~25 min, 12 GB (TORCH_VARIANT=cpu|none: smaller)
~/px4-sitl/build.sh                                        # ~10 min, 4 GB
```
Images are built with your UID/GID so files the containers create in your projects stay yours.

## 3. Start, use, stop
| Command | robotics-humble | px4-sitl |
|---|---|---|
| enter (start/create if needed) | `robotics` | `px4` |
| leave (container keeps running) | `exit` | `exit` |
| stop | `robotics-stop` | `px4-stop` |
| run one command | `~/robotics-humble/run.sh exec <cmd>` | `~/px4-sitl/run.sh exec <cmd>` |
| use a rebuilt image / changed settings | `~/robotics-humble/run.sh recreate` | `~/px4-sitl/run.sh recreate` |
| status | `docker ps -a` | |

Container settings (mounts, devices, extra `docker run` options such as `--device /dev/ttyACM0` or
`-e ROS_DOMAIN_ID=7`) are in each folder's `environment.conf` (`EXTRA_ARGS`); `run.sh recreate` applies them.

Typical sessions:
```bash
# TurtleBot3 + SLAM
robotics   # then: ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py
# UR5 in Gazebo Fortress with MoveIt 2
robotics   # then: ros2 launch ur_simulation_gz ur_sim_moveit.launch.py ur_type:=ur5
# PX4 x500 (Gazebo Harmonic) + ROS 2
px4
px4 bash -c 'MicroXRCEAgent udp4 -p 8888' &
px4 bash -c 'make px4_sitl gz_x500'
robotics   # source /workspace/px4_ros2_ws/install-humble/setup.bash; ros2 topic list
```
Isaac Sim with ROS 2: [isaac-sim-ros2.md](isaac-sim-ros2.md). PX4 details: [px4.md](px4.md). TurtleBot3: [turtlebot3.md](turtlebot3.md).

## 4. Adding things
- **New project**: `~/robotics/projects/<name>/` (own Git repo). It appears at `/workspace/<name>`.
- **New ROS 2 workspace**: `~/robotics/projects/<name>_ws/src`; `colcon build` inside either environment.
- **A Python package**: `pip install --user <pkg>` inside the container respects the numpy/setuptools constraints;
  if it is needed permanently, add it to `robotics-humble/requirements-*.txt` and rebuild.
- **An apt package**: try `sudo apt install` in the container (lost on exit), then add it to the Dockerfile.
- **Another environment**: only with a demonstrated conflict (see ARCHITECTURE.md).

## 5. Safe updates
1. Edit the Dockerfile in the repository (`~/robotics/projects/robotics-dev-environments`) on a branch; `./deploy.sh`.
2. Optional rollback point: `docker tag robotics-humble:latest robotics-humble:previous`.
3. `~/robotics-humble/build.sh && ~/robotics-humble/run.sh recreate`, then `tests/smoke-test-robotics-humble.sh`
   (or the px4-sitl equivalents).
4. If something breaks: `docker tag robotics-humble:previous robotics-humble:latest` and recreate; otherwise
   `docker rmi robotics-humble:previous`. Never `docker system prune` on a machine with other projects.
- PX4 version change: check `docs/en/middleware/uxrce_dds.md` of the new version, update `XRCE_AGENT_VERSION`, run
  `~/robotics/workspace/px4_ros2_ws/sync-px4-msgs.sh`, rebuild px4_msgs.

## 6. Reproduce on another machine
Clone this repository into `~/robotics/projects/`, run `deploy.sh`, build, clone PX4 to `~/PX4-Autopilot` and your
project repositories into `~/robotics/projects/`. The images record their package versions in `/opt/robotics/manifest/`
(`dpkg.txt`, `pip-freeze.txt`) for comparison.

## 7. Health check
`scripts/workstation-check.sh` (read-only): images, workspace links, Git state, archive checksums, disk.

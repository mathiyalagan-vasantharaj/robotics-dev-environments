# Installation, daily use and maintenance

## 1. Host prerequisites (once)
- Ubuntu 22.04, NVIDIA driver ≥ 560 (`nvidia-smi`), Docker Engine (`docker run hello-world` without sudo: user in group `docker`), Git.
- Optional, needs sudo: `sudo apt install docker-compose-v2 docker-buildx` (Compose and BuildKit; the launcher and
  `scripts/build.sh` work without them) and the NVIDIA Container Toolkit for OpenGL on the NVIDIA GPU
  ([gpu-and-gui.md](gpu-and-gui.md)).
- PX4 source: `git clone --recursive -b v1.18.0 https://github.com/PX4/PX4-Autopilot.git ~/PX4-Autopilot`
  (the launcher looks in `~/robotics/simulators/px4-autopilot`, a symlink, or `$PX4_DIR`).
- Isaac Sim 5.1 (optional): NVIDIA's standalone package unpacked to `~/isaacsim`.

## 2. Build
```bash
git clone https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments.git ~/robotics/environments/robotics-dev-environments
cd ~/robotics/environments/robotics-dev-environments
scripts/build.sh                                  # robotics-humble + px4-sitl (~30 min, ~16 GB)
TORCH_VARIANT=cpu scripts/build.sh robotics-humble   # smaller variant (or none)
scripts/install-commands.sh                       # robotics, px4, robotics-stop, px4-stop, robotics-env
```
Images are built with your UID/GID so bind-mounted files stay yours.

## 3. Start, use, stop
```bash
robotics / px4                                # start if needed + open a shell (exit keeps it running)
robotics-stop / px4-stop                      # stop
robotics-env recreate robotics-humble         # after rebuilding the image (or changing --gpu/display settings)
# the full launcher:
scripts/x11-allow.sh                          # once per login, before GUI programs
robotics-env robotics-humble                  # interactive shell, removed on exit
robotics-env start robotics-humble            # background; then:
robotics-env shell robotics-humble            #   more shells
robotics-env start px4-sitl && robotics-env shell px4-sitl
robotics-env status
robotics-env stop px4-sitl | robotics-env stop all
robotics-env --gpu robotics-humble            # NVIDIA GPU (CUDA; plus OpenGL with the toolkit)
robotics-env --device /dev/ttyACM0 px4-sitl   # hardware
```
Compose equivalent: `docker compose --profile robotics-humble up -d` / `docker compose exec robotics-humble bash` /
`docker compose down`.

Typical sessions:
```bash
# TurtleBot3 + SLAM
robotics-env robotics-humble ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py
# UR5 in Gazebo Fortress with MoveIt 2
robotics-env robotics-humble ros2 launch ur_simulation_gz ur_sim_moveit.launch.py ur_type:=ur5
# PX4 x500 (Gazebo Harmonic) + ROS 2
robotics-env start px4-sitl
robotics-env shell px4-sitl bash -c 'MicroXRCEAgent udp4 -p 8888' &
robotics-env shell px4-sitl bash -c 'make px4_sitl gz_x500'
robotics-env robotics-humble   # source /workspaces/px4_ros2_ws/install-humble/setup.bash; ros2 topic list
```
Isaac Sim with ROS 2: [isaac-sim-ros2.md](isaac-sim-ros2.md). PX4 details: [px4.md](px4.md). TurtleBot3: [turtlebot3.md](turtlebot3.md).

## 4. Adding things
- **New project**: `~/robotics/projects/<name>/` (own Git repo). It appears at `/workspace/<name>`.
- **New ROS 2 workspace**: `~/robotics/workspaces/<name>_ws/src`; `colcon build` inside either environment.
- **A Python package**: `pip install --user <pkg>` inside the container respects the numpy/setuptools constraints;
  if it is needed permanently, add it to `robotics-humble/requirements-*.txt` and rebuild.
- **An apt package**: try `sudo apt install` in the container (lost on exit), then add it to the Dockerfile.
- **Another environment**: only with a demonstrated conflict (see ARCHITECTURE.md).

## 5. Safe updates
1. Work on a branch; edit the Dockerfile.
2. Optional rollback point: `docker tag robotics-humble:latest robotics-humble:previous`.
3. `scripts/build.sh <env>`, `robotics-env recreate <env>`, then `tests/smoke-test-robotics-humble.sh` or
   `tests/smoke-test-px4-sitl.sh`.
4. If something breaks: `docker tag robotics-humble:previous robotics-humble:latest` and recreate; otherwise
   `docker rmi robotics-humble:previous`. Never `docker system prune` on a machine with other projects.
- PX4 version change: check `docs/en/middleware/uxrce_dds.md` of the new version, update `XRCE_AGENT_VERSION`, run
  `~/robotics/workspaces/px4_ros2_ws/sync-px4-msgs.sh`, rebuild px4_msgs.

## 6. Reproduce on another machine
Clone this repository, build, create `~/robotics/{projects,workspaces,simulators}` and the PX4 checkout, clone your
project repositories into `projects/`. The images record their package versions in `/opt/robotics/manifest/`
(`dpkg.txt`, `pip-freeze.txt`) for comparison.

## 7. Health check
`scripts/workstation-check.sh` (read-only): images, workspace links, Git state, archive checksums, disk.

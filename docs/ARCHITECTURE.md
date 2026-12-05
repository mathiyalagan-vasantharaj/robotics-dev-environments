# Architecture: native Ubuntu + two Docker environments

```
Ubuntu 22.04 (native)
├── NVIDIA driver 580, Docker Engine, Git            host-level only
├── Isaac Sim 5.1.0            ~/isaacsim            native; own bundled ROS 2 Humble bridge libraries
├── PX4-Autopilot v1.18 source ~/PX4-Autopilot       source on the host, mounted into px4-sitl at /px4
├── QGroundControl (AppImage)                        native
│
├── Docker: robotics-humble    main robotics development
│     ROS 2 Humble desktop, RViz2, rqt, MoveIt 2, ros2_control, Universal Robots (UR5),
│     Gazebo Fortress (ros_gz, ur_simulation_gz) + Gazebo Classic 11 (TurtleBot3 simulations),
│     Nav2, SLAM Toolbox, Cartographer, robot_localization, TurtleBot3,
│     MuJoCo 3.17.0, PyBullet 3.2.7, Gymnasium, PyTorch (CUDA 12.6), Stable-Baselines3, TensorBoard, JupyterLab,
│     colcon/rosdep/vcstool, gdb, ccache, clang-format
│
└── Docker: px4-sitl           drone simulation
      ROS 2 Humble (ros-base), Gazebo Harmonic 8 + ros_gz bridge for Harmonic, PX4 build toolchain,
      Micro XRCE-DDS Agent v2.4.2 (on Humble's Fast DDS 2.6), MAVProxy/pymavlink
```

Both environments are Ubuntu 22.04 + ROS 2 Humble + Python 3.10, so a colcon workspace built in one works in the other.
Source code never lives in a container: `~/robotics/projects` (projects and ROS 2 workspaces) is bind-mounted at
`/workspace`. Each environment is one self-contained folder in the home directory (`~/robotics-humble`, `~/px4-sitl`)
with its Dockerfile, settings (`environment.conf`) and `run.sh`/`build.sh`; images and containers are stored by Docker.

## Why two environments (not one, not one per simulator)
- **Gazebo isolation.** Humble's ROS integration targets Gazebo Fortress (`ros-humble-ros-gz*`); PX4 v1.18 targets Gazebo
  Harmonic on Ubuntu 22.04. The Harmonic bridge package `ros-humble-ros-gzharmonic-bridge` declares
  `Conflicts: ros-humble-ros-gz-bridge`, so both stacks cannot be installed in one image. `px4-sitl` starts from plain
  `ros:humble` and contains no Fortress package (checked in CI).
- **MuJoCo and PyBullet** need no ROS-incompatible dependencies, so they live in `robotics-humble`'s system Python 3.10,
  where ROS 2 nodes can import them. The only conflict is numpy: pip would install numpy 2.x, which breaks Humble's
  compiled Python modules (cv_bridge, message packages) and apt SciPy 1.8. `robotics-humble/constraints.txt` pins
  `numpy==1.21.5` and `setuptools<80` (colcon) for every pip install, including users' (`PIP_CONSTRAINT`).
- **RL / computer vision** (PyTorch, SB3, OpenCV 4.5 shared with cv_bridge) are in the same image, so a ROS node, a
  simulator and a policy run in one process if needed. `TORCH_VARIANT=cpu|none` gives a smaller image.
- **Isaac Sim** stays native: it is a 20+ GB install that works, ships its own Humble bridge (Fast DDS 2.6.10, the same
  series as the containers) and needs the GPU directly.

There are no other images: the former extras (`robotics-ur5-bench`, `robotics-gazebo-harmonic`) were removed. The UR5
benchmark's CI installs its own simulators; locally, MuJoCo/PyBullet runs happen in `robotics-humble` and the Harmonic
Python API (`gz.sim8`) is available in `px4-sitl`.

## Networking (ROS 2 between host, containers and Isaac Sim)
| Setting | Value | Why |
|---|---|---|
| Docker network | `--network host` | DDS discovery without port mapping; nothing is published beyond the host's own sockets |
| IPC | `--ipc host` | Fast DDS shared-memory transport between containers and native Isaac Sim (same UID 1000) |
| `ROS_DOMAIN_ID` | 43 | same everywhere; tests use 87 |
| `ROS_LOCALHOST_ONLY` | 1 | discovery stays on loopback: not visible on the LAN |
| `RMW_IMPLEMENTATION` | `rmw_fastrtps_cpp` | same RMW as Isaac Sim's bridge |
| `PX4_PARAM_UXRCE_DDS_PTCFG` | 1 (px4-sitl) | the XRCE agent bypasses rmw and ignores `ROS_LOCALHOST_ONLY`; this makes PX4 request a localhost-only participant |
| Gazebo transport | `GZ_IP`/`IGN_IP=127.0.0.1`, partitions `robotics-humble` / `px4-sitl` | Fortress and Harmonic on the same host never see each other's topics |

Open ports beyond loopback: only the XRCE agent's UDP 8888 while it runs (PX4 SITL uses it on localhost; a real
flight controller over Ethernet would too). MAVLink in SITL is localhost-only by default (PX4 message on startup).

Inspect across environments (any of them, same domain):
```bash
ros2 node list; ros2 topic list; ros2 topic info -v /fmu/out/vehicle_odometry
ros2 doctor --report | grep -A3 -i "middleware\|network"
```
Multi-machine ROS 2: add `-e ROS_LOCALHOST_ONLY=0 -e PX4_PARAM_UXRCE_DDS_PTCFG=0` to `EXTRA_ARGS` in `~/px4-sitl/environment.conf` and `run.sh recreate` (and the same
`ROS_LOCALHOST_ONLY=0` everywhere), preferably with a non-default `ROS_DOMAIN_ID`.

## Persistent data
| What | Where |
|---|---|
| Projects (source) | `~/robotics/projects` → `/workspace`; top-level symlinks are also mounted at their host path, so `projects/turtlebot3-nav2-slam-rl -> ~/ros2_turtlebot3` resolves in the container |
| ROS 2 workspaces | inside `~/robotics/projects` (e.g. `px4_ros2_ws` → `/workspace/px4_ros2_ws`); colcon output goes to `build-humble/ install-humble/ log-humble/` |
| PX4 source / build | host `~/PX4-Autopilot` → `/px4`; container build output in volume `robotics-px4-build` (host `build/` untouched) |
| Caches | volumes `robotics-ign-cache`, `robotics-gazebo-classic-cache`, `robotics-gz-cache`, `robotics-ccache` |

Containers run as your UID/GID, so files they create are yours. Each environment has one persistent container
(`robotics-humble`, `px4-sitl`): `exit` leaves it running, `robotics-stop`/`px4-stop` stop it, and
`run.sh recreate` replaces it after an image rebuild. Data lives in the mounts and volumes, not in the
container.

## Hardware budget (RTX 4050 6 GB, 40 GB RAM)
- Measured: headless Isaac Sim + ROS 2 bridge ≈ 1.8 GB VRAM; PyTorch idle CUDA context ≈ 0.1-0.5 GB.
- Run one heavy GPU program at a time: Isaac Sim, *or* Gazebo GUI on the NVIDIA GPU, *or* RL training.
- Prefer headless simulation (`HEADLESS=1`, `gz sim -s`, `ign gazebo -s`, `gzserver`, MuJoCo EGL, PyBullet DIRECT).
- Images: robotics-humble 12.2 GB (7 GB of it the CUDA PyTorch layer), px4-sitl 4.0 GB.

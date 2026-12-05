# Workstation layout: native vs. Docker

Current decisions (2026-12-05) for the reference development machine: Ubuntu 22.04, RTX 4050 Laptop GPU (6 GB), NVIDIA driver 580.
This is the single design document of the repository. The earlier Jazzy-centred design notes are in Git history (tag `v0.1.0`).

## Principles
- **ROS 2 Humble is the only maintained ROS distribution**, and it runs in Docker. No ROS 2 is installed natively; Jazzy exists only as optional Dockerfiles.
- **Native (Ubuntu)** for GPU drivers, GPU-heavy GUI simulators, hardware access, and large vendor installs that already work.
- **Docker** for anything that must be reproducible, shared, version-pinned or kept from conflicting with other stacks.
- **No duplicate installations** unless two versions are genuinely required (see Gazebo).

## Decisions

| Component | Where | Why |
|---|---|---|
| NVIDIA driver 580, CUDA user-space libraries | native | Hardware access; containers reuse the host driver through the NVIDIA Container Toolkit |
| **Isaac Sim 5.1.0** (`~/isaacsim`, 18 GB) | **native** (kept as installed) | RTX rendering and GUI need the GPU directly; it works already. A container would need the toolkit plus an ~20 GB NGC image, duplicating the install. Revisit only for headless cloud runs |
| **ROS 2 Humble** | Docker: `robotics-ros-humble-base` (+ `-gazebo`, `-nav`) | Reproducible and isolated (domain 43, per-distro colcon output) |
| Earlier Humble images (`ros_adv_humble`, `ros_sim_humble*`) | retired on the reference machine (2026-12-05) after backing up their containers | Replaced: `ros_sim` → `robotics-ros-humble-gazebo`, `ros_adv` → `robotics-ros-humble-nav`. Dockerfiles stay in `environments/humble/ros_*` for reference |
| Project-specific images that depend on a built workspace (e.g. a HuNav RL setup) | kept as they are | Replaced only once the project is rebuilt and verified in a `robotics-*` image |
| **Gazebo Fortress** (ROS-integrated) | Docker: `robotics-ros-humble-gazebo` | The Gazebo release paired with Humble; UR5 + `ros2_control` validated |
| **Gazebo Harmonic** (Python API) | Docker: `robotics-gazebo-harmonic` | Fortress has no Python API; headless physics for the benchmark, no ROS |
| Gazebo Classic 11 | Docker: `robotics-ros-humble-nav` (TurtleBot3/Nav2 simulations); also native (apt) for PX4's `gazebo-classic` SITL targets | Humble's TurtleBot3 simulations use Classic. End-of-life (Jan 2025): no new work on it beyond these |
| **MuJoCo 3.17** | Docker: `robotics-mujoco` (+ `robotics-ur5-bench`) | Pinned, reproducible, headless rendering (OSMesa). For interactive viewer work a host venv (`pip install mujoco`, ~50 MB) is also fine |
| **PyBullet 3.2.7** | Docker: `robotics-pybullet` (+ `robotics-ur5-bench`, and in `robotics-ros-humble-gazebo` for scripts that load ROS-packaged meshes) | Pinned, reproducible; no compiler needed on the host |
| **PX4 Autopilot v1.18** (`~/PX4-Autopilot`), Micro-XRCE-DDS Agent, QGroundControl | native | Built toolchain and SITL already on the host; QGroundControl is an AppImage; USB/serial links to real vehicles. A PX4 container would duplicate the toolchain; PX4's official `px4io/px4-dev-*` images can be used if a clean build environment is ever needed |
| Drone Python tools (MAVSDK, pymavlink) | native user site-packages | Used with native PX4 |
| Computer vision / RL (CPU) | Docker: `robotics-vision-rl` | OpenCV, PyTorch CPU, Gymnasium (MuJoCo envs), Stable-Baselines3, reproducible |
| GPU training | native venv (e.g. `ws_slam/rl_venv`) or Docker with the NVIDIA Container Toolkit | The toolkit is not installed yet (needs sudo) |

## Environments and names

| Compose service | Container | Image | Purpose |
|---|---|---|---|
| `ros-humble` | `robotics-ros-humble-dev` | `robotics-ros-humble-base` | ROS 2 development: MoveIt 2, ros2_control, UR description |
| `gazebo` | `robotics-gazebo-sim` | `robotics-ros-humble-gazebo` | ROS 2 + Gazebo Fortress simulation, UR, PyBullet |
| `nav` | `robotics-ros-humble-nav` | `robotics-ros-humble-nav` | Mobile robots: Nav2, SLAM, TurtleBot3, Gazebo Classic |
| `mujoco` | `robotics-mujoco` | `robotics-mujoco` | MuJoCo work |
| `pybullet` | `robotics-pybullet` | `robotics-pybullet` | PyBullet work |
| `gazebo-python` | `robotics-gazebo-python` | `robotics-gazebo-harmonic` | Gazebo physics from Python |
| `ur5-benchmark` | `robotics-ur5-benchmark` | `robotics-ur5-bench` | UR5 multi-simulator benchmark runner |
| `vision-rl` | `robotics-vision-rl` | `robotics-vision-rl` | CV + RL on CPU |
| `ros-jazzy`, `gazebo-jazzy` (optional) | `robotics-ros-jazzy-dev`, `robotics-gazebo-jazzy-sim` | built on demand | Future use only; not built on the reference machine |

Without the Compose plugin, `scripts/robotics-env.sh` starts the same environments with the same container names: `list`, `status`, `<env> [command]` (interactive, removed on exit), `start`/`shell`/`stop <env>` (background), `--gpu`. It labels its containers `org.robotics.launcher=robotics-env` and only ever stops those. Persistent data: the mounted workspace and the named cache volumes `robotics-ign-cache`, `robotics-gazebo-classic-cache`.

## Image hierarchy (shared layers, so actual disk use is lower than the sum)
```
python:3.11-slim-bookworm → robotics-python-base → robotics-mujoco → robotics-pybullet → robotics-ur5-bench
                                                              └─ robotics-vision-rl
ros:humble → robotics-ros-humble-base ─┬─ robotics-ros-humble-gazebo
                                       └─ robotics-ros-humble-nav
ubuntu:22.04 → robotics-gazebo-harmonic
```

## Isolation from the legacy environments
| Aspect | Legacy Humble containers | New `robotics-*` environments |
|---|---|---|
| Images / containers | project images kept as they are; never removed without a backup | `robotics-*`; containers are `--rm`, created per session |
| `ROS_DOMAIN_ID` | 30, 31 (earlier setups) | 43 with `ROS_LOCALHOST_ONLY=1` (Jazzy, optional: 42) |
| Colcon output | `build/ install/ log/` | `build-humble/ install-humble/ log-humble/` (`COLCON_DEFAULTS_FILE`, `COLCON_LOG_PATH`) |
| Gazebo | Classic 11 | Fortress (ROS), Harmonic (Python API) |

Only the kernel, NVIDIA driver and Docker engine are shared. No script in this repository removes an image or volume; the launcher only stops its own `--rm` containers.

## Build layout and reproducibility
- Every image is built with the **repository root as build context** (`docker build -f <folder>/Dockerfile .`); shared files such as `scripts/env-check.sh` therefore exist once. `.dockerignore` keeps the context small and free of secrets.
- Tags: `<main version>-<yyyymmdd>` plus a moving `latest` (`robotics-mujoco:3.17.0-20261205`). Results record the **image ID**, never `latest`.
- Simulator versions are pinned (`MUJOCO_VERSION`, `PYBULLET_VERSION` build args; Gazebo by major series). Python dependencies have bounded ranges in `requirements.txt`; `requirements.lock` records the resolved set.
- Each image writes what it contains to `/opt/robotics/manifest/` (`pip-freeze*.txt`, `dpkg.txt`).
- Known limit: base images are referenced by tag and ROS/Gazebo apt packages are not snapshot-pinned, so a rebuild months later can pick up newer patch releases. The manifests show exactly what a given image holds.

## Security rules
1. Containers run as the host user (`dev`, host UID/GID), never as root and never `--privileged`; devices are added explicitly when real hardware is used.
2. No credentials in build contexts or images (`.dockerignore`, `.gitignore`).
3. Only project folders are mounted (`/workspace`), never `~` or `/dev`.
4. X11 access is granted to your own user only: `scripts/x11-allow.sh` (`xhost +SI:localuser:$USER`).
5. Images are not pushed to a registry.

## GUI and GPU
- GUI: run `scripts/x11-allow.sh` once per login session; the launcher and Compose pass `DISPLAY`, the X11 socket and `/dev/dri`, so Gazebo and RViz render with Mesa on the integrated GPU.
- NVIDIA GPU inside containers needs the NVIDIA Container Toolkit on the host (`sudo apt install nvidia-container-toolkit && sudo nvidia-ctk runtime configure --runtime=docker && sudo systemctl restart docker`). Then `robotics-env --gpu <env>` or `docker compose -f compose.yaml -f compose.gpu.yaml …`; both set `--gpus all`, `NVIDIA_DRIVER_CAPABILITIES=all` and the PRIME offload variables for hybrid laptops. Without the toolkit, `--gpu` stops with an explanation. Not yet installed or tested on the reference machine.
- Headless (CI, batch runs): MuJoCo `MUJOCO_GL=osmesa`, PyBullet `DIRECT` + tiny renderer, Gazebo server only (`ign gazebo -s`).

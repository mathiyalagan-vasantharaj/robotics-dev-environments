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
| **ROS 2 Humble** (new) | Docker: `robotics-ros-humble-base` | Reproducible and isolated (domain 43, per-distro colcon output); does not disturb the legacy containers |
| **ROS 2 Humble** (legacy) | Docker: `ros_adv_humble`, `ros_sim_humble`, `slamn1-img`, … | Preserved unchanged; contains work that exists only in container layers |
| **Gazebo Fortress** (ROS-integrated) | Docker: `robotics-ros-humble-gazebo` | The Gazebo release paired with Humble; UR5 + `ros2_control` validated |
| **Gazebo Harmonic** (Python API) | Docker: `robotics-gazebo-harmonic` | Fortress has no Python API; headless physics for the benchmark, no ROS |
| Gazebo Classic 11 | native (apt) | Pre-existing; used by the legacy setups and PX4's classic targets. End-of-life (Jan 2025): do not build new work on it |
| **MuJoCo 3.17** | Docker: `robotics-mujoco` (+ `robotics-ur5-bench`) | Pinned, reproducible, headless rendering (OSMesa). For interactive viewer work a host venv (`pip install mujoco`, ~50 MB) is also fine |
| **PyBullet 3.2.7** | Docker: `robotics-pybullet` (+ `robotics-ur5-bench`) | Pinned, reproducible; no compiler needed on the host |
| **PX4 Autopilot v1.18** (`~/PX4-Autopilot`), Micro-XRCE-DDS Agent, QGroundControl | native | Built toolchain and SITL already work; QGroundControl is an AppImage; USB/serial hardware access |
| Drone Python tools (MAVSDK, pymavlink) | native user site-packages | Used with native PX4 |
| Computer vision / RL (CPU) | Docker: `robotics-vision-rl` (optional, build on demand) | OpenCV, PyTorch CPU, Gymnasium, Stable-Baselines3, reproducible |
| GPU training | native venv (e.g. `ws_slam/rl_venv`) or Docker with the NVIDIA Container Toolkit | The toolkit is not installed yet (needs sudo) |

## Environments and names

| Compose service | Container | Image | Purpose |
|---|---|---|---|
| `ros-humble` | `robotics-ros-humble-dev` | `robotics-ros-humble-base` | ROS 2 development: MoveIt 2, ros2_control, UR description |
| `gazebo` | `robotics-gazebo-sim` | `robotics-ros-humble-gazebo` | ROS 2 + Gazebo Fortress simulation |
| `mujoco` | `robotics-mujoco` | `robotics-mujoco` | MuJoCo work |
| `pybullet` | `robotics-pybullet` | `robotics-pybullet` | PyBullet work |
| `gazebo-python` | `robotics-gazebo-python` | `robotics-gazebo-harmonic` | Gazebo physics from Python |
| `ur5-benchmark` | `robotics-ur5-benchmark` | `robotics-ur5-bench` | UR5 multi-simulator benchmark runner |
| `vision-rl` (optional) | `robotics-vision-rl` | `robotics-vision-rl` | CV + RL on CPU |
| `ros-jazzy`, `gazebo-jazzy` (optional) | `robotics-ros-jazzy-dev`, `robotics-gazebo-jazzy-sim` | built on demand | Future use only; not built on the reference machine |

Without the Compose plugin, `scripts/robotics-env.sh <service>` starts the same environments with the same container names (`robotics-env.sh list` shows build status). On the reference machine it is linked as `robotics-env` in `~/.local/bin`.

## Image hierarchy (shared layers, so actual disk use is lower than the sum)
```
python:3.11-slim-bookworm → robotics-python-base → robotics-mujoco → robotics-pybullet → robotics-ur5-bench
                                                              └─ robotics-vision-rl (optional)
ros:humble → robotics-ros-humble-base → robotics-ros-humble-gazebo
ubuntu:22.04 → robotics-gazebo-harmonic
```

## Isolation from the legacy environments
| Aspect | Legacy Humble containers | New `robotics-*` environments |
|---|---|---|
| Images / containers | `ros_adv_humble`, `ros_sim_humble*`, `slamn1-img`, … : never removed, renamed or rebuilt | `robotics-*`; containers are `--rm`, created per session |
| `ROS_DOMAIN_ID` | 30, 31 | 43 with `ROS_LOCALHOST_ONLY=1` (Jazzy, optional: 42) |
| Colcon output | `build/ install/ log/` | `build-humble/ install-humble/ log-humble/` (`COLCON_DEFAULTS_FILE`, `COLCON_LOG_PATH`) |
| Gazebo | Classic 11 | Fortress (ROS), Harmonic (Python API) |

Only the kernel, NVIDIA driver and Docker engine are shared. No script in this repository removes a container or image.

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
- GUI: run `scripts/x11-allow.sh` once per login session; the launcher and Compose pass `DISPLAY` and the X11 socket. Gazebo and RViz then render with Mesa (software/iGPU).
- GPU inside containers needs the NVIDIA Container Toolkit (`sudo` install; not on the reference machine yet). Then add `--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all` (Compose: `gpus: all`). On hybrid laptops add `__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia`.
- Headless (CI, batch runs): MuJoCo `MUJOCO_GL=osmesa`, PyBullet `DIRECT` + tiny renderer, Gazebo server only (`ign gazebo -s`).

# Compatibility Matrix

- **Status:** Planned, not yet implemented. Versions were checked for planning; nothing is installed or validated yet.
- **Verified:** 2026-12-04

Every row cites how it was verified:
- **[apt]** = official ROS apt index `packages.ros.org/ros2/ubuntu/dists/<codename>/main/binary-amd64/Packages.gz`, downloaded 2026-12-04
- **[pypi]** = `pypi.org/pypi/<pkg>/json`
- **[hub]** = Docker Hub registry API
- **[doc]** = official documentation page (URL in §7)
- **[local]** = measured on the reference development machine

Rows without a tag are inferences and are marked as such.

## 1. Support lifetimes

| Component | Release | End of life | LTS | Source |
|---|---|---|---|---|
| ROS 2 Humble | 2022-05 | **2027-05** | yes | [doc] docs.ros.org Humble release page |
| ROS 2 Jazzy | 2024-05 | **2029-05** | yes | [doc] |
| ROS 2 Kilted | 2025-05 | 2026-11/12 (sources disagree) — **ending now** | no | [doc] |
| ROS 2 Lyrical Luth | **2026-05-22** (GA) | ≈2031-05 (inferred: LTS, 5 years) | yes | [doc] Lyrical release announcement; Gazebo docs label it "LTS" |
| Gazebo Classic 11 | — | **ended 2025-01** | — | [doc] Open Robotics announcement |
| Gazebo Fortress | 2021-09 | **2027-05** | yes | [doc] gazebosim.org/docs/all/releases |
| Gazebo Harmonic | 2023-09 | **2029-05** | yes | [doc] |
| Gazebo Ionic | 2024-09 | 2026-12 | no | [doc] |
| Gazebo Jetty | 2025-09 | **2031-05** | yes | [doc] |
| Isaac Sim 5.1.0 | 2025-10 | **marked "Unsupported release"** (newer 6.x exist) | — | [doc] Isaac Sim 5.1 requirements page banner |
| Ubuntu 22.04 (host) | 2022-04 | standard support 2027-04 | yes | general knowledge (not re-verified) |

> **Corrections to earlier planning notes:**
> - Fortress ends **May 2027**, not Sep 2026.
> - ROS 2 Lyrical **is released** and pairs with Gazebo Jetty.
> - The official Isaac Sim 5.1 minimum is **RTX 4080 / 16 GB VRAM**.

## 2. Official ROS ↔ Gazebo pairing

Source: [doc] gazebosim.org/docs/all/ros_installation.
Legend: ✅ recommended · ⚡ possible, use with caution · ❌ incompatible.

| ROS 2 | Fortress | Harmonic | Ionic | Jetty |
|---|---|---|---|---|
| Humble | ✅ | ⚡ | ❌ | ❌ |
| Jazzy | ❌ | ✅ | ❌ | ❌ |
| Kilted | ❌ | ⚡ | ✅ | ❌ |
| Lyrical | ❌ | ⚡ | ⚡ | ✅ |

## 3. Binary package availability per ROS distribution [apt]

Versions are as published on 2026-12-04. "Built" is the build date of the package in the index.

| Package | Humble (jammy) | Jazzy (noble) | Kilted (noble) | Lyrical (resolute 26.04) |
|---|---|---|---|---|
| desktop | 0.10.0 | 0.11.0 | 0.12.0 | 0.13.0 |
| ros_gz (bridge, sim) | 0.244.27 (Fortress) | 1.0.25 (Harmonic) | 2.1.19 | 3.0.10 (Jetty) |
| gz_ros2_control | 0.7.21 | 1.2.20 | 2.0.17 | 3.0.9 |
| ros2_control / controllers | 2.54.4 / 2.54.1 | 4.50.0 / 4.43.1 | 5.21.0 / 5.19.0 | 6.10.1 / 6.9.0 |
| MoveIt 2 (+ move_group, moveit_py) | 2.5.10 | **2.12.4** | 2.14.3 | 2.15.2 |
| pick_ik (IK plugin) | 1.1.2 | 1.1.2 | 1.1.2 | 1.1.3 |
| UR meta / ur_robot_driver | 2.17.0 | **3.10.0** | 4.11.0 | 6.1.0 |
| ur_description | 2.16.0 | 3.6.1 | 4.4.1 | 4.3.1 |
| ur_moveit_config | 2.17.0 | 3.10.0 | 4.11.0 | 6.1.0 |
| ur_simulation_gz | 0.6.0 | **2.6.0** | 2.6.0 | 2.5.0 |
| mujoco_ros2_control | 0.1.4 | 0.1.4 | 0.1.4 | 0.1.2 |
| mujoco_vendor (bundled MuJoCo) | 0.1.2 | 0.1.2 (**MuJoCo 3.12.0**) | 0.1.2 | 0.1.0 |
| navigation2 / slam_toolbox | 1.1.20 / 2.6.10 | 1.3.14 / 2.8.5 | 1.4.2 / 2.9.0 | 1.5.2 / 2.10.0 |
| cv_bridge | 3.2.1 | 4.1.0 | 4.1.0 | 4.1.0 |
| Latest rebuild seen | 2026-11-23 | 2026-11-09 | 2026-11-29 | **2026-09-30** (less recent sync) |

**Every package the UR5 benchmark needs exists as a binary for Humble, Jazzy and Lyrical.**

**UR5 (CB3) vs UR5e on Jazzy, verified against GitHub `jazzy` branches on 2026-12-04:**
- `Universal_Robots_ROS2_Description` has `config/ur5/` **and** `config/ur5e/`, among 18 models.
- `Universal_Robots_ROS2_GZ_Simulation/ur_simulation_gz/launch/ur_sim_control.launch.py` lists `ur_type` choices including `"ur5"` and `"ur5e"`. Both launch files (`ur_sim_control`, `ur_sim_moveit`) exist.

→ The classic **UR5** remains a first-class model on Jazzy.

## 4. Simulators: native Python packages

| Package | Latest | Released | Python | Linux x86_64 wheels | Notes |
|---|---|---|---|---|---|
| `mujoco` | **4.1.0** | 2026-12-01 | ≥ 3.11 | pure-Python meta-package → `mujoco-core` + `mujoco-studio` 4.1.0 | **New major version** (4.0.1 came out 2026-11-11). Packaging changed. [pypi] |
| `mujoco` (3.x line) | **3.17.0** | 2026-10-22 | 3.10–3.15 | cp310 … cp315 | Last 3.x release; the version already used on the reference machine [pypi][local] |
| `pybullet` | **3.2.7** | 2025-01-30 | — | cp36 … **cp311 only** (no cp312+) | On Python ≥ 3.12 it compiles from an 80 MB sdist. Upstream development is slow (no release for ~2 years) [pypi] |
| Gazebo Harmonic | via `ros-jazzy-gz-sim-vendor` 0.0.13 / `ros-jazzy-ros-gz` | — | — | apt | Default physics: DART (Bullet-featherstone plugin also available) (inference from Gazebo docs; verify during validation) |
| Isaac Sim | 5.1.0 rc.19 (installed) | — | 3.11 (bundled) | — | Host install, unchanged |

## 5. Python version per environment (the critical constraint)

| Environment | OS userspace | Python | MuJoCo 3.17 | MuJoCo 4.1 | PyBullet 3.2.7 | rclpy |
|---|---|---|---|---|---|---|
| Jazzy container | Ubuntu 24.04 | 3.12 | ✅ wheel | ✅ | ⚠️ source build | ✅ (Jazzy) |
| Lyrical container | Ubuntu 26.04 | 3.13+ (inferred) | ✅ wheel | ✅ | ⚠️ source build | ✅ (Lyrical) |
| Humble container | Ubuntu 22.04 | 3.10 | ✅ | ❌ (needs ≥ 3.11) | ✅ wheel | ✅ (Humble) |
| `python:3.11-slim-bookworm` | Debian 12 | 3.11 | ✅ | ✅ | ✅ wheel | ❌ (no ROS) |
| Isaac Sim 5.1 | host 22.04 | 3.11 (bundled) | ✅ | ✅ | ✅ | internal Humble bridge |

→ **Python 3.11 is the only version that runs MuJoCo 3.17/4.x, PyBullet 3.2.7 and Isaac Sim's Python from wheels.**

## 6. Host and container tooling

| Item | Status | Source |
|---|---|---|
| Docker Engine `docker.io` 29.1.3 | installed | [local] |
| `docker-compose-v2` (Ubuntu) | candidate **2.40.3** in jammy-updates | [local] `apt-cache policy` |
| `docker-buildx` (Ubuntu) | candidate **0.30.1** | [local] |
| Docker CE + plugins | available from docker.com. Docker documents `docker.io` / `docker-compose-v2` as conflicting packages to remove first | [doc] docs.docker.com |
| NVIDIA Container Toolkit | **1.20.2** in NVIDIA's apt repo. Supports Ubuntu 22.04 and Docker ≥ 19.03. Configures the runtime with `nvidia-ctk runtime configure --runtime=docker` (writes `/etc/docker/daemon.json`) | [doc] + repo index |
| NVIDIA driver 580.196.07 (reference machine) | ≥ 580.65.06, the Isaac Sim 5.1 tested Linux driver | [local] + [doc] |
| Base images | `ros:jazzy-ros-base` (updated 2026-12-02), `ros:lyrical-ros-base`, `ros:humble-ros-base`, `python:3.11-slim-bookworm` (2026-11-24) | [hub] |
| ROS apt snapshots | `snapshots.ros.org/jazzy/` has dated snapshots (latest seen 2026-11-16), enabling reproducible rebuilds | [local] curl |

### Isaac Sim 5.1 hardware fit [doc]

| | Minimum | Reference development machine |
|---|---|---|
| GPU | GeForce RTX 4080 | RTX 4050 Laptop |
| VRAM | 16 GB | **6 GB** ⚠️ |
| RAM | 32 GB | 38 GB ✅ |
| CPU cores | 4 | 10C/16T ✅ |
| Driver (Linux) | 580.65.06 | 580.196.07 ✅ |

From the docs: "Due to VRAM constraints, some tutorials and benchmarks may not run on GPU below the minimum specifications." On Ubuntu 22.04, Isaac Sim 5.1 loads its **internal Humble** ROS libraries automatically. The internal Jazzy libraries are used on Ubuntu 24.04 [doc].

## 7. Sources

- ROS 2 release pages: <https://docs.ros.org/en/humble/Releases.html>, <https://docs.ros.org/en/jazzy/Releases.html>, Lyrical GA announcement <https://discourse.openrobotics.org/t/ros-2-lyrical-luth-released/55021>, Lyrical release timeline <https://docs.ros.org/en/lyrical/Releases/lyrical/release-timeline.html>. docs.ros.org blocked automated full-page reads; dates come from search snippets of those pages.
- Gazebo releases: <https://gazebosim.org/docs/all/releases>; ROS pairing: <https://gazebosim.org/docs/all/ros_installation>; Ionic EOL notice: <https://discourse.openrobotics.org/t/gazebo-ionic-reaching-end-of-life-in-december-2026/57981>
- Isaac Sim 5.1 requirements: <https://docs.isaacsim.omniverse.nvidia.com/5.1.0/installation/requirements.html>; release notes: <https://docs.isaacsim.omniverse.nvidia.com/5.1.0/overview/release_notes.html>
- UR GZ simulation: <https://index.ros.org/r/ur_simulation_gz/>; UR Jazzy migration notes: <https://docs.universal-robots.com/Universal_Robots_ROS2_Documentation/doc/migration_jazzy.html>
- mujoco_ros2_control: <https://control.ros.org/jazzy/doc/mujoco_ros2_control/doc/index.html>, <https://discourse.openrobotics.org/t/introducing-mujoco-ros2-control-high-fidelity-simulation-for-ros-2/52683>
- PyPI: <https://pypi.org/project/mujoco/>, <https://pypi.org/project/pybullet/>
- NVIDIA Container Toolkit: <https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html>
- Docker on Ubuntu: <https://docs.docker.com/engine/install/ubuntu/>; Ubuntu `docker-compose-v2`: <https://launchpad.net/ubuntu/+source/docker-compose-v2>
- ROS apt index: `http://packages.ros.org/ros2/ubuntu/dists/{jammy,noble,resolute}/main/binary-amd64/Packages.gz`; snapshots: `http://snapshots.ros.org/`

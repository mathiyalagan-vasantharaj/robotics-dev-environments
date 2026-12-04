# Naming convention for Docker resources

Applies to **new** environments only. Existing legacy images and containers keep their names (see the table at the end).

## Pattern

| Resource | Pattern | Examples |
|---|---|---|
| Image | `robotics-<stack>[-<distro>][-<component>]` | `robotics-ros-humble-base`, `robotics-ros-humble-gazebo`, `robotics-gazebo-harmonic`, `robotics-python-base`, `robotics-mujoco`, `robotics-pybullet`, `robotics-ur5-bench` |
| Image tag | `<main version>-<yyyymmdd>` plus a moving `latest` | `robotics-mujoco:3.17.0-20261205`, `robotics-ros-humble-gazebo:humble-fortress-20261205` |
| Container | `robotics-<purpose>[-<role>]`, role ∈ `dev`, `sim`, `test` | `robotics-ros-humble-dev`, `robotics-gazebo-sim`, `robotics-mujoco`, `robotics-ur5-benchmark` (see `docs/workstation-layout.md`) |
| Named volume | `robotics-<purpose>` | `robotics-ign-cache` (Gazebo Fortress model cache) |
| Network | `robotics-net` (only when host networking is not used) | — |
| Compose project | `robotics` | — |

Roles:
- `dev`: interactive shell with source bind-mounted; long-lived is fine because nothing valuable lives in the container.
- `sim`: runs a simulator (GUI or headless).
- `test`: throw-away (`--rm`), no network, no host mounts; used by `tests/`.
- `bench`: benchmark runs; records image ID and config with every result.

Rules:
1. Lowercase, hyphen-separated, always prefixed `robotics-`, so `docker ps -a --filter name=robotics-` lists everything this repository manages.
2. Experiment records store the **image ID** (sha256), never `latest`.
3. ROS 2 Humble containers set `ROS_DOMAIN_ID=43` and `ROS_LOCALHOST_ONLY=1` (optional Jazzy: 42 and `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`).

## Legacy resources (kept as they are)

| Name | Type | Role |
|---|---|---|
| `ros_adv_humble`, `ros_adv_container` | image, container | Humble: Nav2 / SLAM / TurtleBot3 (ROS_DOMAIN_ID 30) |
| `ros_sim_humble`, `ros_sim_container` | image, container | Humble: MoveIt 2 / ros2_control / PyBullet (ROS_DOMAIN_ID 31) |
| `ros_sim_humble_ur_ready`, `ros_sim_humble_ur_gz_ready`, `ros_sim_humble_ur5_path_planning_final` | images | Snapshots of the Humble UR5 work |
| `slamn1-img`, `slamn1` | image, container | Humble SLAM / Nav2 / RL workspace (`ws_slam` bind mount) |
| `neurobo_sims` | image | MuJoCo/PyBullet image used by an Isaac-capture project's `run.sh` (kept) |

They are not renamed: renaming would gain nothing and risk breaking the scripts and bind mounts that use them.

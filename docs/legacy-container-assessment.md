# Legacy container assessment (2026-12-04)

> **Status 2026-12-05:** on the reference machine these containers were backed up (writable-layer user files, package lists, run configuration) and retired; replacements are `robotics-ros-humble-gazebo` and `robotics-ros-humble-nav`. This assessment is kept as the record of why.

Method: read-only metadata (`docker image inspect`, `docker history`, `docker inspect`, `docker ps --size`) and the Dockerfiles. No legacy container was started and no legacy image was run.

## Images

| Image | Size | Created | Origin | Reproducible? |
|---|---|---|---|---|
| `ros_adv_humble` | 5.87 GB | 2026-04-18 | `environments/humble/ros_adv/Dockerfile` | mostly: apt packages and TurtleBot3 `humble` branches unpinned |
| `ros_sim_humble` | 5.04 GB | 2026-04-18 | `environments/humble/ros_sim/Dockerfile` | mostly: unpinned apt and pip |
| `ros_sim_humble_ur_ready` | 5.23 GB | 2026-05-26 | `docker commit` of `ros_sim_container` | **no**: no Dockerfile; history shows the container's run command |
| `ros_sim_humble_ur_gz_ready` | 5.50 GB | 2026-05-27 | `docker commit` | **no** |
| `ros_sim_humble_ur5_path_planning_final` | 5.54 GB | 2026-05-29 | `docker commit` | **no** |
| `slamn1-img` | 5.56 GB | 2026-03-26 | `~/ros2_turtlebot3/Dockerfile` (third-party course template, ubuntu:22.04 + ROS Humble from apt) | partly: unpinned apt/pip, ROS key via deprecated `apt-key` |
| `neurobo_sims` | 1.47 GB | 2026-12-04 | `~/neurobo_isaac/docker/sims` | partly: `pip install mujoco pybullet …` unpinned |

Sizes are as reported by `docker images` and include shared parent layers; unique sizes: `docker system df -v` for unique sizes.

## Containers

| Container | Writable layer (data only inside the container) | Privileged | Network / IPC | Mounts |
|---|---|---|---|---|
| `ros_adv_container` | **7.41 GB** | yes | host / host | `ros_adv_ws` → `/root/turtlebot3_ws`, X11 |
| `ros_sim_container` | **498 MB** | yes | host / host | `ros_sim_ws` → `/root/robot_sim_ws`, X11 |
| `slamn1` | 4.6 MB | no (its script would add `--privileged -v /dev:/dev`) | host / host | `ws_slam` → `/ws_slam`, X11 |

All run as root. `ROS_DOMAIN_ID`: 30 (`ros_adv`, `slamn1`), 31 (`ros_sim`).

**Risk:** the 7.41 GB and 498 MB writable layers are lost on `docker rm`. Before any future retirement: `docker cp` the relevant paths out (the Phase 1 audit found PX4 and course work under `/root`), or `docker commit` to a dated image.

## Classification

| Item | Decision | Reason |
|---|---|---|
| Humble Dockerfiles and scripts | **legacy, frozen** | they reproduce the working images; changing them risks the environment |
| UR snapshot images | **legacy, preserved** | only copy of the configured UR5/Gazebo state; not rebuildable |
| Legacy containers | **legacy, preserved** | hold data that exists nowhere else |
| Package selections (MoveIt, ros2_control, Nav2, SLAM, vision) | **reused** | carried into `robotics-ros-jazzy-base` (Nav2/SLAM via `WITH_NAV=1`) |
| Host networking, IPC host, X11 mount | **reused** | carried into `compose.yaml` |
| `--privileged`, `-v /dev:/dev`, root user, `xhost +local:docker` | **refactored** | replaced by non-root user, explicit devices, `x11-allow.sh` |
| `docker rm -f` / `--rm` on a named dev container | **refactored** | new dev containers keep no unique data; only `*-test` containers use `--rm` |
| `docker commit` snapshots | **refactored** | new images are always built from committed Dockerfiles with lock files |
| Unpinned apt/pip | **refactored** | pip lock files; apt manifest in `/opt/robotics/manifest/dpkg.txt` |

See also [`reuse-assessment.md`](reuse-assessment.md) and [`naming-convention.md`](naming-convention.md).

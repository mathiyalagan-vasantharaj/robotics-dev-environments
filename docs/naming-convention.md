# Naming convention for Docker resources

## The two main environments
| Environment (launcher / Compose) | Image | Container |
|---|---|---|
| `robotics-humble` | `robotics-humble:latest` (+ `humble-<yyyymmdd>`) | `robotics-humble` |
| `px4-sitl` | `px4-sitl:latest` (+ `v1.18-<yyyymmdd>`) | `px4-sitl` |

These two names were chosen by the user and intentionally break the old `robotics-` prefix rule for `px4-sitl`.
Everything created by this repository is labelled instead: launcher containers carry `org.robotics.launcher=robotics-env`,
Compose containers `org.robotics.launcher=compose`. `docker ps -a --filter label=org.robotics.launcher` lists them all.

## Other resources
| Resource | Pattern | Examples |
|---|---|---|
| Project-specific extra image | `robotics-<purpose>` | `robotics-ur5-bench`, `robotics-gazebo-harmonic` |
| Image tag | `<main version>-<yyyymmdd>` plus a moving `latest` | `px4-sitl:v1.18-20261205` |
| Named volume | `robotics-<purpose>` | `robotics-ign-cache`, `robotics-px4-build`, `robotics-ccache` |
| Throw-away test container | `<environment>-...-test` | `px4-sitl-test` |
| Compose project | `robotics` | — |

Rules:
1. Lowercase, hyphen-separated.
2. Experiment records store the **image ID** (sha256), never `latest`.
3. ROS 2 containers set `ROS_DOMAIN_ID=43` and `ROS_LOCALHOST_ONLY=1`; tests use private domains (87).
4. No new environment without a demonstrated technical reason (see `ARCHITECTURE.md`).

## Retired resources (reference machine)
2026-12-05: `ros_adv_*`, `ros_sim_*` (backed up in `~/robotics-archive/container-backup-2026-12-05/`);
`robotics-ros-humble-{base,gazebo,nav}`, `robotics-vision-rl`, `robotics-{python-base,mujoco,pybullet}` and the
intermediate `robotics-{ros-humble-dev,ml-dev,px4-dev}` (all superseded by the two main environments);
`slamn1` + `slamn1-img` (image saved with `docker save` in `~/robotics-archive/docker-images-2026-12-05/`).

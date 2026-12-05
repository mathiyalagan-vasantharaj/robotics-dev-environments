# Naming convention for Docker resources

## The two main environments
| Environment (folder) | Image | Container |
|---|---|---|
| `~/robotics-humble` | `robotics-humble:latest` | `robotics-humble` (persistent) |
| `~/px4-sitl` | `px4-sitl:latest` | `px4-sitl` (persistent) |

These two names were chosen by the user and intentionally break the old `robotics-` prefix rule for `px4-sitl`.
Everything created by this repository is labelled instead: containers created by `run.sh` carry `org.robotics.launcher=robotics-env`,
Compose containers `org.robotics.launcher=compose`. `docker ps -a --filter label=org.robotics.launcher` lists them all.

## Other resources
| Resource | Pattern | Examples |
|---|---|---|
| Image tag | `latest` only (optionally a temporary `previous` during updates) | `px4-sitl:latest` |
| Named volume | `robotics-<purpose>` | `robotics-ign-cache`, `robotics-px4-build`, `robotics-ccache` |
| Throw-away test container | `<environment>-...-test` | `px4-sitl-test` |
| Compose project | `robotics` | — |

Rules:
1. Lowercase, hyphen-separated.
2. Experiment records store the **image ID** (sha256), never `latest`.
3. ROS 2 containers set `ROS_DOMAIN_ID=43` and `ROS_LOCALHOST_ONLY=1`; tests use private domains (87).
4. No new environment without a demonstrated technical reason (see `ARCHITECTURE.md`).

## Retired resources (reference machine)
2026-12-05: `ros_adv_*`, `ros_sim_*` (their own work moved to `~/robotics/ros2-coursework/`);
`robotics-ros-humble-{base,gazebo,nav}`, `robotics-vision-rl`, `robotics-{python-base,mujoco,pybullet}` and the
intermediate `robotics-{ros-humble-dev,ml-dev,px4-dev}` (all superseded by the two main environments);
`slamn1` + `slamn1-img`, `robotics-ur5-bench`, `robotics-gazebo-harmonic`, `neurobo_sims` (rebuildable from
`~/robotics/isaac-sim-capture/docker/sims/Dockerfile`), all dated tags. No image backups are kept.

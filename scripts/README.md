# scripts

| Script | Purpose |
|---|---|
| `robotics-env.sh` | Launcher: `list`, `status`, `[--gpu] <env> [command]`, `start`/`shell`/`stop <env>` (no Compose needed; `--help` for details) |
| `build-humble.sh` | Build `robotics-ros-humble-base`, `-gazebo`, `-nav` |
| `build-python-sims.sh` | Build `robotics-python-base`, `-mujoco`, `-pybullet`, `-ur5-bench`, `-gazebo-harmonic`, `-vision-rl` (`WITH_VISION_RL=0` skips it) |
| `build-jazzy.sh` | Optional: build the ROS 2 Jazzy images (not used on the reference machine) |
| `env-check.sh` | Report user, Python, simulator and ROS versions, GPU and display inside a container (installed as `env-check` in every image) |
| `x11-allow.sh` | Allow containers running as your user to use the X11 display |
| `workstation-check.sh` | Read-only health check (see below) |

Build scripts only create or retag `robotics-*` images; no script removes, rebuilds or renames an existing (legacy) image or container.

## `workstation-check.sh`

Read-only health check: legacy Humble images, containers, bind-mount sources and frozen checkout; `robotics-*` images; workspace symlinks; Git repository state; disk. Exits 1 if a preservation check fails. Defaults match the reference development machine; override with `ROBOTICS_ROOT`, `LEGACY_REPO`, `LEGACY_HEAD`, `LEGACY_IMAGES`, `LEGACY_CONTAINERS`.

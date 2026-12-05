# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [Unreleased]

### Fixed
- robotics-humble: `GAZEBO_MODEL_PATH` includes the TurtleBot3 models, so `nav2_bringup tb3_simulation_launch.py`
  finds `model://turtlebot3_world` (Gazebo otherwise stalled on the online model database and the robot never spawned).

### Changed
- robotics-humble: `PYTEST_ADDOPTS=-p no:anyio` (anyio, pulled in by jupyterlab, registers a pytest plugin that needs
  pytest >= 7; Ubuntu 22.04 ships 6.2.5, so pytest crashed at startup). TurtleBot3 workspace bind-mounted at
  `/ws_slam`, the path its scripts and hunav_ws build use.

### Fixed
- `groups: cannot find name for group ID 110`: `run.sh` now names the host groups it passes in (render, video,
  dialout) inside the container, also for existing containers.
### Added
- `px4-sitl/px4-sim`: one command inside px4-sitl that starts the XRCE agent and `make px4_sitl gz_x500`
  (bind-mounted to /usr/local/bin/px4-sim; no image rebuild).

### Changed: flat ~/robotics
- Both containers mount `~/robotics` itself at `/workspace` (no `projects/` level). `workstation-check.sh` now checks
  the final layout (folders, images, containers, commands) instead of archive and legacy-checkout preservation.

### Changed: one self-contained folder per environment
- `robotics-humble/` and `px4-sitl/` are complete build contexts (Dockerfile, `environment.conf`, `run.sh`, `build.sh`,
  `compose.yml`, configs); `deploy.sh` copies them to `~/robotics-humble` and `~/px4-sitl` and installs `robotics`,
  `px4`, `robotics-stop`, `px4-stop`. Removed the shared launcher `scripts/robotics-env.sh`, `scripts/build.sh`,
  `scripts/install-commands.sh`, `scripts/x11-allow.sh` and the root Compose files.
- Projects and ROS 2 workspaces are both under `~/robotics/projects` (mounted at `/workspace`); the separate
  `/workspaces` mount is gone. Jazzy folders are self-contained too (`jazzy/build.sh`).

### Changed: two-environment architecture
- **`robotics-humble`** (one image) replaces `robotics-ros-humble-base`, `-gazebo`, `-nav`, `robotics-vision-rl` and the
  standalone `robotics-python-base`, `-mujoco`, `-pybullet` images: ROS 2 Humble, Fortress + Classic, MoveIt 2, UR, Nav2,
  SLAM, TurtleBot3, MuJoCo 3.17.0, PyBullet 3.2.7, PyTorch (`TORCH_VARIANT=cu126|cpu|none`), SB3. pip is constrained to
  numpy 1.21.5 and setuptools < 80 so the Humble apt packages and colcon keep working.
- **`px4-sitl`**: built from `ros:humble` (no Fortress inside), Gazebo Harmonic + `ros-humble-ros-gzharmonic-bridge`,
  PX4 toolchain, Micro XRCE-DDS Agent v2.4.2 built on Humble's Fast DDS 2.6 (the agent's superbuild branch no longer
  exists upstream), `PX4_PARAM_UXRCE_DDS_PTCFG=1` so PX4 topics reach localhost-only ROS 2 nodes.
- `extras/ur5-bench` is self-contained (Python 3.11 + the benchmark's lock file); `extras/gazebo-harmonic` unchanged.
- Launcher: environments `robotics-humble`, `px4-sitl` (old names are aliases), `-e VAR=value`, `~/robotics/workspaces`
  mounted at `/workspaces`, top-level workspace symlink targets mounted so symlinked projects resolve.
- `scripts/build.sh` replaces `build-humble.sh` and `build-python-sims.sh`; Compose files renamed to `docker-compose.yml`
  / `docker-compose.gpu.yml` with the two services; CI builds both environments.
- Docs: `ARCHITECTURE.md`, `COMPATIBILITY_MATRIX.md`, `INSTALLATION.md`, `TROUBLESHOOTING.md` replace
  `workstation-layout.md` and `compatibility-matrix.md`; legacy `environments/humble/ros_adv|ros_sim` Dockerfiles removed
  (still in Git history and in the `ros2-subject-containers` repository).

### Changed: exactly two images and two persistent containers
- Removed `extras/` (ur5-bench, gazebo-harmonic) and dated image tags; `scripts/build.sh` builds only `:latest`.
- `robotics-env enter|start` keep one persistent container per environment; `recreate` replaces it; `status` lists stopped ones.
- `scripts/install-commands.sh`: `robotics`, `px4`, `robotics-stop`, `px4-stop` (GPU, X11, mounts configured).

### Added
- `tests/smoke-test-px4-sitl.sh` (build, x500 takeoff, ROS 2 across containers), `tests/smoke-test-isaac-ros2.sh`.

## [Unreleased before the two-environment change]

### Changed
- All images build with the repository root as context; one shared `scripts/env-check.sh` instead of four copies. CI checks every Dockerfile `COPY` source.
- Design documentation consolidated into `docs/workstation-layout.md`; the Jazzy-era `architecture.md`, `docker-design.md` and `coexistence.md` were removed (see tag v0.1.0).
- README rewritten as a getting-started guide.

### Added
- `scripts/robotics-env.sh`: launcher for every environment, no Compose needed: `list`, `status`, interactive runs, `start`/`shell`/`stop`, `--gpu`, persistent cache volumes, `/dev/dri` passthrough. Only stops containers it created (label `org.robotics.launcher`).
- `robotics-ros-humble-nav`: Nav2, SLAM Toolbox, Cartographer, robot_localization, TurtleBot3, Gazebo Classic; smoke test runs the TurtleBot3 world headless.
- `compose.gpu.yaml`: optional NVIDIA GPU override; `nav` Compose service.
- `robotics-vision-rl` is built by `build-python-sims.sh` (skip with `WITH_VISION_RL=0`) and smoke-tested.

### Changed (environments)
- `robotics-ros-humble-gazebo` includes PyBullet 3.2.7 for scripts that load ROS-packaged meshes.
- `workstation-check.sh` checks the kept project environments and archive checksums.

### Fixed
- Gazebo model-cache volume was root-owned and not writable by `dev`; `/home/dev/.ignition` is now created owned by `dev`, and Compose and the launcher share the volume name `robotics-ign-cache`.
- The launcher refuses a missing workspace folder instead of letting Docker create it as root.
- `compose.yaml` volume lists were nested (invalid for Compose); CI now checks both Compose files.

## [0.2.0] - 2026-12-05

### Added
- `robotics-ros-humble-base` and `robotics-ros-humble-gazebo` (Gazebo Fortress, `ign_ros2_control`, `ur_simulation_gz`) with build script, smoke tests and CI job.
- `robotics-gazebo-harmonic`: Gazebo Harmonic Python API on Ubuntu 22.04, no ROS.
- Optional `python-sims/vision-rl` (OpenCV, PyTorch CPU, Gymnasium, Stable-Baselines3).
- `docs/workstation-layout.md`: native vs. Docker decisions; `scripts/workstation-check.sh`.

### Changed
- ROS 2 Humble is the maintained distribution; Jazzy images are optional and not built locally.
- `compose.yaml`: generic container names, configurable workspace mount.

## [0.1.0] - 2026-12-04

### Added (branch feature/reusable-environments)
- Python simulator images `robotics-python-base`, `robotics-mujoco` (3.17.0), `robotics-pybullet` (3.2.7) with build script, lock files and smoke tests.
- Jazzy images `robotics-ros-jazzy-base`, `robotics-ros-jazzy-gazebo` with build script and smoke tests (UR5 in Gazebo Harmonic with ros2_control).
- `robotics-ur5-bench` image (MuJoCo + PyBullet + pytest) for the benchmark.
- Legacy container assessment; CI (shellcheck, compose parse, python-sims build + smoke tests).
- `compose.yaml`, naming convention, reuse assessment, `env-check` and `x11-allow` scripts.

### Changed
- Moved the existing ROS 2 Humble setups to `environments/humble/` (content unchanged, marked legacy/frozen).

### Added
- Repository layout separated by ROS distribution: `environments/humble/`, `environments/jazzy/`, `python-sims/`, `scripts/`, `docs/`.
- Design documents: architecture, compatibility matrix, Docker design, coexistence.
- MIT license, contribution conventions, `.dockerignore`, `.gitattributes`.

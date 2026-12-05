# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [Unreleased]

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

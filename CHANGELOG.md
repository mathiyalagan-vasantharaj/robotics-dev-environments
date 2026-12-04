# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [Unreleased]

### Added (branch feature/reusable-environments)
- Python simulator images `robotics-python-base`, `robotics-mujoco` (3.17.0), `robotics-pybullet` (3.2.7) with build script, lock files and smoke tests.
- Draft Jazzy Dockerfiles `robotics-ros-jazzy-base`, `robotics-ros-jazzy-gazebo` (not yet built).
- `compose.yaml`, naming convention, reuse assessment, `env-check` and `x11-allow` scripts.

### Changed
- Moved the existing ROS 2 Humble setups to `environments/humble/` (content unchanged, marked legacy/frozen).

### Added
- Repository layout separated by ROS distribution: `environments/humble/`, `environments/jazzy/`, `python-sims/`, `scripts/`, `docs/`.
- Design documents: architecture, compatibility matrix, Docker design, coexistence.
- MIT license, contribution conventions, `.dockerignore`, `.gitattributes`.

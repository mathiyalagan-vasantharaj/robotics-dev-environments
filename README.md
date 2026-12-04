# robotics-dev-environments

Reproducible Docker development environments for robotics work, **separated by ROS 2 distribution**.

| Environment | Folder | Status | Purpose |
|---|---|---|---|
| ROS 2 **Humble** + Gazebo Classic 11 | [`environments/humble/`](environments/humble/) | **legacy / frozen** | Existing TurtleBot3, Nav2/SLAM, UR5 MoveIt projects. Kept unchanged. |
| ROS 2 **Jazzy** + Gazebo **Harmonic** | [`environments/jazzy/`](environments/jazzy/) | **built and smoke-tested** (headless) | UR5 multi-simulator benchmark (Gazebo, ros2_control, MoveIt 2) |
| Python simulators (MuJoCo, PyBullet), no ROS | [`python-sims/`](python-sims/) | **built and smoke-tested** | Lightweight simulator images for the benchmark |

By design, the two ROS distributions do not share images, containers, workspaces or `ROS_DOMAIN_ID`s (both validated side by side on the reference machine).
See [`docs/coexistence.md`](docs/coexistence.md).

## Documentation

- [`docs/architecture.md`](docs/architecture.md): design decisions and why
- [`docs/compatibility-matrix.md`](docs/compatibility-matrix.md): planned ROS / Gazebo / simulator versions and support lifetimes (checked 2026-12-04)
- [`docs/docker-design.md`](docs/docker-design.md): image hierarchy, tagging, Compose, pinning, security rules
- [`docs/naming-convention.md`](docs/naming-convention.md): names for images, containers, volumes and networks
- [`docs/legacy-container-assessment.md`](docs/legacy-container-assessment.md): inventory and risks of the legacy images and containers
- [`docs/reuse-assessment.md`](docs/reuse-assessment.md): what was reused, refactored or kept legacy from the Humble setup
- [`CONTRIBUTING.md`](CONTRIBUTING.md): branch, commit and versioning conventions

## Quick start (python-sims)

```bash
./scripts/build-python-sims.sh        # builds robotics-python-base, robotics-mujoco, robotics-pybullet
./tests/smoke-test-python-sims.sh     # headless physics + rendering checks in throw-away containers
./scripts/build-jazzy.sh              # robotics-ros-jazzy-base, robotics-ros-jazzy-gazebo
./tests/smoke-test-jazzy.sh           # ROS 2, Gazebo Harmonic, UR5 with ros2_control
docker run --rm -it -v "$PWD":/workspace robotics-mujoco:latest   # interactive shell
```

## Host requirements (Jazzy / python-sims, planned)

Ubuntu 22.04 or newer, Docker Engine with the Compose v2 and Buildx plugins, NVIDIA driver and NVIDIA Container Toolkit for GPU access.

## License

[MIT](LICENSE). Docker images built from this repository install third-party software (ROS 2, Gazebo, MuJoCo, PyBullet, …) under their own licenses.

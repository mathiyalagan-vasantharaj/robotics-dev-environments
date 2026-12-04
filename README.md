# robotics-dev-environments

Reproducible Docker development environments for robotics work, **separated by ROS 2 distribution**.

| Environment | Folder | Status | Purpose |
|---|---|---|---|
| ROS 2 **Humble** + Gazebo **Fortress** (new, reusable) | [`environments/humble/ros-base`](environments/humble/ros-base/), [`environments/humble/gazebo`](environments/humble/gazebo/) | **built and smoke-tested** (headless) | The maintained ROS 2 environment: MoveIt 2, ros2_control, UR simulation |
| ROS 2 Humble + Gazebo Classic 11 (legacy) | [`environments/humble/ros_adv`, `ros_sim`](environments/humble/) | **legacy / frozen** | Existing TurtleBot3, Nav2/SLAM, UR5 MoveIt projects. Kept unchanged. |
| ROS 2 Jazzy + Gazebo Harmonic | [`environments/jazzy/`](environments/jazzy/) | **optional, not built on the reference machine** | Kept for future use; validated once on 2026-12-04 |
| Python simulators (MuJoCo, PyBullet, Gazebo Harmonic Python API), no ROS | [`python-sims/`](python-sims/) | **built and smoke-tested** | Simulator images for the UR5 benchmark |

ROS 2 Humble is the only locally maintained ROS distribution. Distributions never share images, containers or `ROS_DOMAIN_ID`s (legacy 30/31, new Humble 43, Jazzy 42), and colcon writes `build-<distro>`, `install-<distro>`, `log-<distro>` so a workspace never mixes build outputs.
See [`docs/coexistence.md`](docs/coexistence.md).

## Documentation

- [`docs/workstation-layout.md`](docs/workstation-layout.md): **current** decisions: what runs natively vs. in Docker, environment names
- [`docs/architecture.md`](docs/architecture.md): design decisions and why
- [`docs/compatibility-matrix.md`](docs/compatibility-matrix.md): planned ROS / Gazebo / simulator versions and support lifetimes (checked 2026-12-04)
- [`docs/docker-design.md`](docs/docker-design.md): image hierarchy, tagging, Compose, pinning, security rules
- [`docs/naming-convention.md`](docs/naming-convention.md): names for images, containers, volumes and networks
- [`docs/legacy-container-assessment.md`](docs/legacy-container-assessment.md): inventory and risks of the legacy images and containers
- [`docs/reuse-assessment.md`](docs/reuse-assessment.md): what was reused, refactored or kept legacy from the Humble setup
- [`CONTRIBUTING.md`](CONTRIBUTING.md): branch, commit and versioning conventions

## Quick start

```bash
./scripts/build-python-sims.sh        # robotics-python-base, -mujoco, -pybullet, -ur5-bench, -gazebo-harmonic
./tests/smoke-test-python-sims.sh     # headless physics + rendering checks in throw-away containers
./scripts/build-humble.sh             # robotics-ros-humble-base, robotics-ros-humble-gazebo (Fortress)
./tests/smoke-test-humble.sh          # ROS 2 Humble, Gazebo Fortress, UR5 with ros2_control
./scripts/workstation-check.sh        # read-only: legacy environment intact, images, links, repos, disk
scripts/robotics-env.sh list                        # environments and build status
scripts/robotics-env.sh ros-humble                  # interactive shell; also: gazebo, mujoco, pybullet, gazebo-python, ur5-benchmark
docker compose --profile ros-humble run --rm ros-humble   # with the Compose v2 plugin (see docs/workstation-layout.md)
# optional, not built locally: ./scripts/build-jazzy.sh && ./tests/smoke-test-jazzy.sh
docker run --rm -it -v "$PWD":/workspace robotics-mujoco:latest   # interactive shell
```

## Host requirements

Ubuntu 22.04 or newer, Docker Engine with the Compose v2 and Buildx plugins, NVIDIA driver and NVIDIA Container Toolkit for GPU access.

## License

[MIT](LICENSE). Docker images built from this repository install third-party software (ROS 2, Gazebo, MuJoCo, PyBullet, …) under their own licenses.

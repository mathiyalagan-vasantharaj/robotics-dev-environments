# robotics-dev-environments

Reproducible robotics workstation on **native Ubuntu 22.04 + two Docker environments**:

| Environment | Purpose | Contents |
|---|---|---|
| **`robotics-humble`** | main robotics development | ROS 2 Humble, RViz2, MoveIt 2, ros2_control, UR5, Gazebo Fortress + Classic, Nav2, SLAM Toolbox, Cartographer, TurtleBot3, MuJoCo 3.17, PyBullet 3.2.7, PyTorch (CUDA 12.6), Gymnasium, Stable-Baselines3 |
| **`px4-sitl`** | drone simulation | PX4 v1.18 SITL toolchain (host source mounted), Gazebo Harmonic + x500, ros_gz for Harmonic, Micro XRCE-DDS Agent v2.4.2, ROS 2 Humble |

Native on the host: NVIDIA driver, Docker, Isaac Sim 5.1 (talks to both environments over ROS 2), PX4 source,
QGroundControl. Two environments because Humble's Gazebo (Fortress) and PX4's Gazebo (Harmonic) have conflicting ROS
bridge packages; everything else fits in `robotics-humble`. Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Layout on the workstation
```
~/robotics-humble/        Dockerfile, environment.conf, run.sh, build.sh, compose.yml, configs   (deployed copy)
~/px4-sitl/               same for px4-sitl                                                      (deployed copy)
~/robotics/projects/      your source code, mounted at /workspace in both containers
~/PX4-Autopilot/          PX4 source, mounted at /px4 in px4-sitl
~/isaacsim/               native Isaac Sim
```
Images and containers live in Docker (`docker images`, `docker ps -a`), not in these folders.
This repository (in `~/robotics/projects/robotics-dev-environments`) is the versioned source of the two folders.

## Quick start
```bash
./deploy.sh                      # copy robotics-humble/ and px4-sitl/ to ~ and install the commands below
~/robotics-humble/build.sh       # build robotics-humble:latest (~25 min; TORCH_VARIANT=cpu|none for a smaller image)
~/px4-sitl/build.sh              # build px4-sitl:latest

robotics                         # start robotics-humble if needed, open a shell (exit leaves it running)
px4                              # start px4-sitl if needed, open a shell in /px4
robotics-stop                    # stop robotics-humble (container kept)
px4-stop                         # stop px4-sitl
```
Both containers get `~/robotics/projects` at `/workspace`, the X11 display, `/dev/dri`, the NVIDIA GPU (CUDA) and the
host network. After rebuilding an image: `~/robotics-humble/run.sh recreate` (or `~/px4-sitl/run.sh recreate`).
Each folder also has a `compose.yml` for Docker Compose users.

## Documentation
| Document | Contents |
|---|---|
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | design decisions, networking (ROS 2 across containers and Isaac Sim), persistent data, GPU budget |
| [COMPATIBILITY_MATRIX.md](docs/COMPATIBILITY_MATRIX.md) | versions per environment, their sources, what was tested |
| [INSTALLATION.md](docs/INSTALLATION.md) | setup, start/stop, typical sessions, adding projects, safe updates, reproducing on another machine |
| [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | known problems and fixes |
| [px4.md](docs/px4.md), [isaac-sim-ros2.md](docs/isaac-sim-ros2.md), [turtlebot3.md](docs/turtlebot3.md), [gpu-and-gui.md](docs/gpu-and-gui.md) | topic guides |
| [naming-convention.md](docs/naming-convention.md) | image, container and volume names |

## Repository layout
```
robotics-humble/   self-contained environment folder (build context): Dockerfile, environment.conf, run.sh, build.sh, compose.yml, configs
px4-sitl/          same for px4-sitl (run.sh and build.sh are identical in both; settings are in environment.conf)
deploy.sh          copies both folders to ~ and installs robotics, px4, robotics-stop, px4-stop
jazzy/             optional future ROS 2 Jazzy images (not built)
scripts/           workstation-check.sh (read-only health check)
tests/             smoke tests: robotics-humble, px4-sitl, Isaac Sim ROS 2; Dockerfile check
docs/              architecture, compatibility, installation, troubleshooting, topic guides
```

## Tests
```bash
tests/smoke-test-robotics-humble.sh     # ROS 2, MuJoCo, PyBullet, PyTorch, Fortress UR5, TurtleBot3 + SLAM (headless)
tests/smoke-test-px4-sitl.sh            # PX4 build, x500 in Gazebo Harmonic, XRCE agent, takeoff, ROS 2 across containers
tests/smoke-test-isaac-ros2.sh          # native Isaac Sim publishes /clock, robotics-humble receives it
```

## License
MIT, see [LICENSE](LICENSE).

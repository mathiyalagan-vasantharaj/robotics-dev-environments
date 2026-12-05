# robotics-dev-environments

Reproducible robotics workstation on **native Ubuntu 22.04 + two Docker environments**:

| Environment | Purpose | Contents |
|---|---|---|
| **`robotics-humble`** | main robotics development | ROS 2 Humble, RViz2, MoveIt 2, ros2_control, UR5, Gazebo Fortress + Classic, Nav2, SLAM Toolbox, Cartographer, TurtleBot3, MuJoCo 3.17, PyBullet 3.2.7, PyTorch (CUDA 12.6), Gymnasium, Stable-Baselines3 |
| **`px4-sitl`** | drone simulation | PX4 v1.18 SITL toolchain (host source mounted), Gazebo Harmonic + x500, ros_gz for Harmonic, Micro XRCE-DDS Agent v2.4.2, ROS 2 Humble |

Native on the host: NVIDIA driver, Docker, Isaac Sim 5.1 (talks to both environments over ROS 2), PX4 source,
QGroundControl. Two environments because Humble's Gazebo (Fortress) and PX4's Gazebo (Harmonic) have conflicting ROS
bridge packages; everything else fits in `robotics-humble`. Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Quick start
```bash
scripts/build.sh                 # build both images: robotics-humble:latest, px4-sitl:latest
scripts/install-commands.sh      # installs robotics, px4, robotics-stop, px4-stop, robotics-env into ~/.local/bin

robotics                         # start robotics-humble if needed, open a shell (exit leaves it running)
px4                              # start px4-sitl if needed, open a shell (PX4 source at /px4)
robotics-stop                    # stop robotics-humble (container kept)
px4-stop                         # stop px4-sitl
```
Both environments mount `~/robotics/projects` at `/workspace` and `~/robotics/workspaces` at `/workspaces`, use the X11
display, `/dev/dri`, the NVIDIA GPU (CUDA) and the host network. After rebuilding an image: `robotics-env recreate <env>`.
Docker Compose works too (`docker-compose.yml`, GPU override `docker-compose.gpu.yml`).

## Documentation
| Document | Contents |
|---|---|
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | design decisions, networking (ROS 2 across containers and Isaac Sim), persistent data, GPU budget |
| [COMPATIBILITY_MATRIX.md](docs/COMPATIBILITY_MATRIX.md) | versions per environment, their sources, what was tested |
| [INSTALLATION.md](docs/INSTALLATION.md) | setup, start/stop, typical sessions, adding projects, safe updates, reproducing on another machine |
| [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | known problems and fixes |
| [px4.md](docs/px4.md), [isaac-sim-ros2.md](docs/isaac-sim-ros2.md), [turtlebot3.md](docs/turtlebot3.md), [gpu-and-gui.md](docs/gpu-and-gui.md) | topic guides |
| [naming-convention.md](docs/naming-convention.md) | image, container and volume names |

## Layout
```
robotics-humble/   Dockerfile, pip constraints + requirements, colcon defaults, TurtleBot3 .repos
px4-sitl/          Dockerfile, PX4 Python requirements, pip constraints
jazzy/             optional future ROS 2 Jazzy images (not built)
scripts/           robotics-env launcher, build.sh, env-check, x11-allow, workstation-check
tests/             smoke tests: robotics-humble, px4-sitl, Isaac Sim ROS 2; Dockerfile check
```

## Tests
```bash
tests/smoke-test-robotics-humble.sh     # ROS 2, MuJoCo, PyBullet, PyTorch, Fortress UR5, TurtleBot3 + SLAM (headless)
tests/smoke-test-px4-sitl.sh            # PX4 build, x500 in Gazebo Harmonic, XRCE agent, takeoff, ROS 2 across containers
tests/smoke-test-isaac-ros2.sh          # native Isaac Sim publishes /clock, robotics-humble receives it
```

## License
MIT, see [LICENSE](LICENSE).

# robotics-dev-environments

Reproducible Docker environments for robotics development: **ROS 2 Humble** with MoveIt 2 and ros2_control,
**Gazebo** (Fortress with ROS, Classic for Nav2/TurtleBot3, Harmonic from Python), **MuJoCo**, **PyBullet**, and a
computer-vision / reinforcement-learning image. Every environment runs as your own user, mounts only your
project folder, and is removed when it stops; your projects and simulator model caches persist.

| Environment (`robotics-env …`) | Image | Contents | Status |
|---|---|---|---|
| `ros-humble` | `robotics-ros-humble-base` | ROS 2 Humble, MoveIt 2, ros2_control, UR description, cv_bridge, OpenCV | built, smoke-tested |
| `gazebo` | `robotics-ros-humble-gazebo` | + Gazebo Fortress 6, `ros_gz`, `ign_ros2_control`, `ur_simulation_gz`, PyBullet 3.2.7 | built, smoke-tested (UR5 + ros2_control) |
| `nav` | `robotics-ros-humble-nav` | + Nav2, SLAM Toolbox, Cartographer, robot_localization, TurtleBot3, Gazebo Classic 11 | built, smoke-tested (TurtleBot3 world, headless) |
| `mujoco` | `robotics-mujoco` | Python 3.11, MuJoCo 3.17.0, NumPy/SciPy | built, smoke-tested |
| `pybullet` | `robotics-pybullet` | + PyBullet 3.2.7 | built, smoke-tested |
| `gazebo-python` | `robotics-gazebo-harmonic` | Ubuntu 22.04, Gazebo Harmonic gz-sim 8 Python API, no ROS | built, smoke-tested |
| `ur5-benchmark` | `robotics-ur5-bench` | MuJoCo + PyBullet + pytest for [ur5-multi-simulator-benchmark](https://github.com/mathiyalagan-vasantharaj/ur5-multi-simulator-benchmark) | built, tested |
| `vision-rl` | `robotics-vision-rl` | + OpenCV, PyTorch (CPU), Gymnasium, Stable-Baselines3 | built, smoke-tested (`WITH_VISION_RL=0` skips it) |
| Jazzy | `robotics-ros-jazzy-*` | ROS 2 Jazzy + Gazebo Harmonic | optional, future use; [`environments/jazzy/`](environments/jazzy/) |

Native vs. Docker decisions (Isaac Sim, PX4, GPU drivers stay on the host): [`docs/workstation-layout.md`](docs/workstation-layout.md).

## Requirements
- Ubuntu 22.04 or newer with Docker Engine; your user in the `docker` group.
- Optional: Docker Compose v2 plugin (`sudo apt install docker-compose-v2`); the launcher script does not need it.
- Optional, for GPU inside containers: NVIDIA driver + NVIDIA Container Toolkit.
- Disk: about 6 GB for the three ROS 2 images and 4.5 GB for the Python images including vision-rl (layers are shared).

## Getting started
```bash
git clone https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments.git
cd robotics-dev-environments

./scripts/build-humble.sh                # ROS 2 Humble + Gazebo Fortress images
./scripts/build-python-sims.sh           # MuJoCo, PyBullet, Gazebo Harmonic, benchmark images
./tests/smoke-test-humble.sh             # optional: headless checks, incl. a UR5 trajectory in Gazebo
./tests/smoke-test-python-sims.sh

ln -s "$PWD/scripts/robotics-env.sh" ~/.local/bin/robotics-env   # optional: put the launcher on PATH
robotics-env list                        # which environments are built
```

## Daily use
```bash
robotics-env list                        # environments, build status, purpose
robotics-env ros-humble                  # interactive shell, ROS 2 sourced; removed on exit
robotics-env nav bash -c 'ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py'
robotics-env mujoco python3 my_script.py # run one command and exit
robotics-env start gazebo                # keep running in the background ...
robotics-env shell gazebo                # ... open more shells in it ...
robotics-env stop gazebo                 # ... and stop it (container removed; data persists)
robotics-env status                      # running environments
robotics-env --gpu gazebo                # NVIDIA GPU (needs the NVIDIA Container Toolkit)
ROBOTICS_WORKSPACE=~/code/my_ws robotics-env ros-humble   # mount another folder as /workspace
```
- **Persistent:** the workspace (default `~/robotics/projects`, mounted at `/workspace`) and the model-cache volumes `robotics-ign-cache`, `robotics-gazebo-classic-cache`. Everything else in a container is temporary.
- **Safety:** the launcher labels its containers (`org.robotics.launcher=robotics-env`) and only stops those; it never removes images, volumes or other containers.
- **GUI** (RViz, Gazebo, MuJoCo viewer): run `./scripts/x11-allow.sh` once per login session; `/dev/dri` is passed through for Mesa acceleration.
- **GPU:** install the NVIDIA Container Toolkit, then use `--gpu` (launcher) or `-f compose.gpu.yaml` (Compose). See [`docs/workstation-layout.md`](docs/workstation-layout.md#gui-and-gpu).
- Inside a container: `env-check` prints versions, user, ROS domain and display. ROS 2 uses `ROS_DOMAIN_ID=43`, localhost-only discovery; colcon writes `build-humble/`, `install-humble/`, `log-humble/`.
- **Compose** instead of the launcher: `docker compose --profile nav run --rm nav` (profiles: `ros-humble`, `gazebo`, `nav`, `mujoco`, `pybullet`, `gazebo-python`, `ur5-benchmark`, `vision-rl`).

## Repository layout
```
environments/humble/   ros-base/, gazebo/, nav/ (maintained) · ros_adv/, ros_sim/ (earlier setup, reference only)
environments/jazzy/    optional future Dockerfiles
python-sims/           python-base → mujoco → pybullet → ur5-bench; mujoco → vision-rl; gazebo-harmonic
scripts/               build, launcher, env-check, X11, workstation health check
tests/                 headless smoke tests (also run in CI)
docs/                  workstation-layout (design), naming convention, compatibility matrix, legacy assessment
compose.yaml           the same environments as Compose services; compose.gpu.yaml adds NVIDIA GPU access
```
All images build with the repository root as context (`docker build -f <folder>/Dockerfile .`).

## Documentation
- [`docs/workstation-layout.md`](docs/workstation-layout.md): native vs. Docker, environment names, isolation, reproducibility, security, GUI/GPU
- [`docs/naming-convention.md`](docs/naming-convention.md): names for images, containers and volumes
- [`docs/compatibility-matrix.md`](docs/compatibility-matrix.md): ROS / Gazebo / simulator versions and support lifetimes (checked 2026-12-04)
- [`docs/legacy-container-assessment.md`](docs/legacy-container-assessment.md), [`docs/reuse-assessment.md`](docs/reuse-assessment.md): the legacy Humble setup and what was reused
- [`scripts/README.md`](scripts/README.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CHANGELOG.md`](CHANGELOG.md)

## Earlier environments
`environments/humble/ros_adv` and `ros_sim` are the original Humble + Gazebo Classic setups, kept unchanged for
reference. `robotics-ros-humble-nav` replaces `ros_adv` and `robotics-ros-humble-gazebo` replaces `ros_sim`. Their
`run.sh` removes and recreates a container with `docker rm -f`; read
[`environments/humble/README.md`](environments/humble/README.md) before using them.

## License
[MIT](LICENSE). The images install third-party software (ROS 2, Gazebo, MuJoCo, PyBullet, …) under their own licenses.

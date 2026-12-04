# robotics-dev-environments

Reproducible Docker environments for robotics development: **ROS 2 Humble** with MoveIt 2 and ros2_control,
**Gazebo** (Fortress with ROS, Harmonic from Python), **MuJoCo**, **PyBullet**, and an optional
computer-vision / reinforcement-learning image. Every environment runs as your own user, mounts only your
project folder and is removed when you exit.

| Environment (`robotics-env …`) | Image | Contents | Status |
|---|---|---|---|
| `ros-humble` | `robotics-ros-humble-base` | ROS 2 Humble, MoveIt 2, ros2_control, UR description, cv_bridge, OpenCV (Nav2/SLAM: `WITH_NAV=1`) | built, smoke-tested |
| `gazebo` | `robotics-ros-humble-gazebo` | + Gazebo Fortress 6, `ros_gz`, `ign_ros2_control`, `ur_simulation_gz` | built, smoke-tested (UR5 + ros2_control) |
| `mujoco` | `robotics-mujoco` | Python 3.11, MuJoCo 3.17.0, NumPy/SciPy | built, smoke-tested |
| `pybullet` | `robotics-pybullet` | + PyBullet 3.2.7 | built, smoke-tested |
| `gazebo-python` | `robotics-gazebo-harmonic` | Ubuntu 22.04, Gazebo Harmonic gz-sim 8 Python API, no ROS | built, smoke-tested |
| `ur5-benchmark` | `robotics-ur5-bench` | MuJoCo + PyBullet + pytest for [ur5-multi-simulator-benchmark](https://github.com/mathiyalagan-vasantharaj/ur5-multi-simulator-benchmark) | built, tested |
| `vision-rl` | `robotics-vision-rl` | + OpenCV, PyTorch (CPU), Gymnasium, Stable-Baselines3 | optional, build on demand |
| Jazzy | `robotics-ros-jazzy-*` | ROS 2 Jazzy + Gazebo Harmonic | optional, future use; [`environments/jazzy/`](environments/jazzy/) |

Native vs. Docker decisions (Isaac Sim, PX4, GPU drivers stay on the host): [`docs/workstation-layout.md`](docs/workstation-layout.md).

## Requirements
- Ubuntu 22.04 or newer with Docker Engine; your user in the `docker` group.
- Optional: Docker Compose v2 plugin (`sudo apt install docker-compose-v2`); the launcher script does not need it.
- Optional, for GPU inside containers: NVIDIA driver + NVIDIA Container Toolkit.
- Disk: about 4 GB for the ROS 2 images, 2.5 GB for the Python simulator images (layers are shared).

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
robotics-env ros-humble                  # shell with ROS 2 sourced; ~/robotics/projects is /workspace
robotics-env gazebo bash -c 'ros2 launch ur_simulation_gz ur_sim_control.launch.py ur_type:=ur5'
robotics-env mujoco python3 my_script.py # run one command and exit
ROBOTICS_WORKSPACE=~/code/my_ws robotics-env ros-humble   # mount another folder as /workspace
```
- GUI programs (RViz, Gazebo GUI, MuJoCo viewer): run `./scripts/x11-allow.sh` once per login session.
- Inside a container: `env-check` prints versions, user, ROS domain and display.
- ROS 2 Humble uses `ROS_DOMAIN_ID=43`, localhost-only discovery, and colcon writes `build-humble/`, `install-humble/`, `log-humble/`.
- With Compose instead of the launcher: `docker compose --profile ros-humble run --rm ros-humble` (profiles: `ros-humble`, `gazebo`, `mujoco`, `pybullet`, `gazebo-python`, `ur5-benchmark`, `vision-rl`).

## Repository layout
```
environments/humble/   ros-base/, gazebo/ (maintained) · ros_adv/, ros_sim/ (legacy, frozen)
environments/jazzy/    optional future Dockerfiles
python-sims/           python-base → mujoco → pybullet → ur5-bench; gazebo-harmonic; vision-rl (optional)
scripts/               build, launcher, env-check, X11, workstation health check
tests/                 headless smoke tests (also run in CI)
docs/                  workstation-layout (design), naming convention, compatibility matrix, legacy assessment
compose.yaml           the same environments as Compose services
```
All images build with the repository root as context (`docker build -f <folder>/Dockerfile .`).

## Documentation
- [`docs/workstation-layout.md`](docs/workstation-layout.md): native vs. Docker, environment names, isolation, reproducibility, security, GUI/GPU
- [`docs/naming-convention.md`](docs/naming-convention.md): names for images, containers and volumes
- [`docs/compatibility-matrix.md`](docs/compatibility-matrix.md): ROS / Gazebo / simulator versions and support lifetimes (checked 2026-12-04)
- [`docs/legacy-container-assessment.md`](docs/legacy-container-assessment.md), [`docs/reuse-assessment.md`](docs/reuse-assessment.md): the legacy Humble setup and what was reused
- [`scripts/README.md`](scripts/README.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CHANGELOG.md`](CHANGELOG.md)

## Legacy environments
`environments/humble/ros_adv` and `ros_sim` are the original Humble + Gazebo Classic setups, kept byte-for-byte
unchanged for existing projects. Their `run.sh` removes and recreates a container with `docker rm -f`; read
[`environments/humble/README.md`](environments/humble/README.md) before using them.

## License
[MIT](LICENSE). The images install third-party software (ROS 2, Gazebo, MuJoCo, PyBullet, …) under their own licenses.

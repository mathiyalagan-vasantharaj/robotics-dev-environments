# Humble environments

ROS 2 Humble is the locally maintained ROS distribution. This folder holds the **new reusable images** and,
separately, the **legacy frozen setup**.

## Reusable images (built and smoke-tested 2026-12-05)

| Image | Dockerfile | Contents |
|---|---|---|
| `robotics-ros-humble-base` | [`ros-base/`](ros-base/) | ROS 2 Humble, MoveIt 2, ros2_control, UR description / MoveIt config, cv_bridge, OpenCV; Nav2 packages without a simulator with `--build-arg WITH_NAV=1` (usually use `robotics-ros-humble-nav`) |
| `robotics-ros-humble-gazebo` | [`gazebo/`](gazebo/) | + Gazebo **Fortress** 6.18 (`ros_gz`), `ign_ros2_control`, `ur_simulation_gz`, PyBullet 3.2.7 |
| `robotics-ros-humble-nav` | [`nav/`](nav/) | + Nav2, SLAM Toolbox, Cartographer, robot_localization, TurtleBot3, Gazebo **Classic** 11 (`gazebo_ros_pkgs`); `TURTLEBOT3_MODEL=burger` |

- Rules: non-root user `dev` (host UID), `ROS_DOMAIN_ID=43`, `ROS_LOCALHOST_ONLY=1` (legacy containers use 30/31), not privileged.
- Colcon output goes to `build-humble/`, `install-humble/`, `log-humble/` (`COLCON_DEFAULTS_FILE`).
- Build: `../../scripts/build-humble.sh` (images 2.7 GB and 3.5 GB, layers shared). Test: `../../tests/smoke-test-humble.sh`.
- Tested: packages, UR5 URDF, pub/sub on domain 43, Fortress headless, UR5 in Fortress with `ros2_control` executing a trajectory (final error < 1e-5 rad); `nav`: TurtleBot3 world in Gazebo Classic publishes `/odom` (headless).
- Fortress is the Gazebo release paired with Humble. It has no Python API, so the benchmark's Python Gazebo adapter uses `robotics-gazebo-harmonic` (Ubuntu 22.04, gz-sim 8, no ROS).

```bash
docker run --rm -it --network host -v "$PWD":/workspace robotics-ros-humble-gazebo:latest \
  ros2 launch ur_simulation_gz ur_sim_control.launch.py ur_type:=ur5 gazebo_gui:=false launch_rviz:=false
```

# Legacy environment (frozen)

These files are the original ROS 2 Humble Docker setup, moved here unchanged with `git mv` (history is preserved: `git log --follow <file>`).

| Folder | Image | Container | ROS_DOMAIN_ID | Contents |
|---|---|---|---|---|
| `ros_adv/` | `ros_adv_humble` | `ros_adv_container` | 30 | Humble desktop, Gazebo Classic 11, Nav2, slam_toolbox, Cartographer, robot_localization |
| `ros_sim/` | `ros_sim_humble` | `ros_sim_container` | 31 | Humble desktop, Gazebo Classic 11, MoveIt 2, ros2_control, PyBullet |

## ⚠️ Status: frozen, images retired on the reference machine

- On the reference machine the images and containers built from these folders were retired on 2026-12-05 after a backup of their containers. Replacements: `ros_sim` → `robotics-ros-humble-gazebo`, `ros_adv` → `robotics-ros-humble-nav`.

- This environment is kept as is: not upgraded, migrated or rebuilt. The scripts are kept
  unchanged, for reference and history only.
- **Do not run `run.sh` or `build.sh` — not from this repository and not from the original checkout.**
  - **Container deletion:** `run.sh` runs `docker rm -f ros_adv_container` / `ros_sim_container`
    before starting a new container.
  - **Data loss:** anything stored only inside the existing container (its writable layer, not in a
    bind mount) is permanently lost.
  - **Workspace path:** `run.sh` derives the workspace as `<script folder>/../ros_*_ws` and creates it
    if missing. Run from this repository it resolves to `environments/humble/ros_*_ws`, an empty
    folder, not the original workspace, so the new container starts without your existing work.
  - **Image rebuild:** `build.sh` runs `docker build -t ros_adv_humble .` / `ros_sim_humble .`, which
    rebuilds the image and moves the existing tag to the new build.
- New work goes into the new images above and [`../../python-sims/`](../../python-sims/).

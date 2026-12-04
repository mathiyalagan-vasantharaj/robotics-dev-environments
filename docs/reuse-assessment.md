# Reuse assessment of the legacy Humble setup

Source: `environments/humble/ros_adv` and `environments/humble/ros_sim` (unchanged since commit `d62e1b6`).

## Reused in the new environments

| Legacy element | Reused as |
|---|---|
| Official `ros:<distro>` base image | `ros:jazzy-ros-base` for `robotics-ros-jazzy-base` |
| Package selection for manipulation: MoveIt 2, ros2_control, ros2_controllers, xacro, robot/joint state publishers, tf2 tools, RViz 2 | `robotics-ros-jazzy-base` |
| Package selection for mobile robots: Nav2, slam_toolbox, Cartographer, robot_localization | optional build arg `WITH_NAV=1` in `robotics-ros-jazzy-base` |
| Vision: cv_bridge, image_transport, OpenCV | `robotics-ros-jazzy-base` |
| Host networking + `--ipc=host`, X11 socket mount | Compose `x-common` |
| Bind-mounted workspace | Source bind mount + named volume for build output |
| Per-environment `ROS_DOMAIN_ID` (30, 31) | New environments use 42 |

## Refactored (not carried over as-is)

| Legacy pattern | Problem | New approach |
|---|---|---|
| `--privileged`, root user | Full host device access; root-owned files in the workspace | Non-root user with host UID/GID; devices added explicitly |
| `xhost +local:docker` | Every local container can use the display | `scripts/x11-allow.sh` (`xhost +SI:localuser:$USER`) |
| `docker rm -f` before `run` | Deletes the container and its unsaved data | No script removes containers; `test` containers use `--rm` |
| `pip3 install pybullet numpy …` unpinned | Silent upgrades break reproducibility | Pinned versions + `requirements.lock` from the built image |
| `ros-humble-gazebo-*` (Gazebo Classic 11) | Classic is end-of-life | Gazebo Harmonic via `ros-jazzy-ros-gz` |
| Workspace cloned into the image, then copied into the bind mount | Two diverging copies | Source lives on the host only |
| `source …` lines appended to `/root/.bashrc` | Root-only; hidden configuration | Entrypoint sources ROS for every user |

## Kept as legacy

The Humble Dockerfiles, scripts, images, containers and workspaces stay unchanged (see `environments/humble/README.md`). Humble projects keep using them until they are retired by an explicit decision.

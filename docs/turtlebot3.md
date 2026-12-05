# TurtleBot3, Nav2 and SLAM (ROS 2 Humble)

Everything below runs in `robotics` (`robotics-humble`). `TURTLEBOT3_MODEL=burger` is preset;
change it with `export TURTLEBOT3_MODEL=waffle_pi`. Run `run.sh (it grants X access automatically)` first for the GUIs.

## Simulation (Gazebo Classic, as in the official Humble TurtleBot3 packages)
```bash
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py          # or empty_world / turtlebot3_house
ros2 run turtlebot3_teleop teleop_keyboard                          # second shell: robotics
```
Use `robotics` once and `robotics` for every further terminal.

## SLAM
```bash
ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true           # SLAM Toolbox
ros2 launch turtlebot3_cartographer cartographer.launch.py use_sim_time:=true # or Cartographer
ros2 run nav2_map_server map_saver_cli -f /workspace/<project>/maps/my_map    # save into your project
```

## Navigation (Nav2)
```bash
ros2 launch turtlebot3_navigation2 navigation2.launch.py use_sim_time:=true map:=/workspace/<project>/maps/my_map.yaml
```

## Multi-robot
Use namespaces per robot (`ros2 launch nav2_bringup cloned_multi_tb3_simulation_launch.py` is the Nav2 reference) and keep
all robots on the same `ROS_DOMAIN_ID`. Several containers on the same host share discovery automatically (host network).

## Real robot
- Robot and PC on the same network: start with `robotics` and `export ROS_LOCALHOST_ONLY=0`, and set the same
  `ROS_DOMAIN_ID` on the robot (or `export ROS_DOMAIN_ID=<robot's id>` in the container).
- OpenCR/USB on this PC: `add `--device /dev/ttyACM0` to EXTRA_ARGS in environment.conf, then ./run.sh recreate` (your user must be in `dialout` on the host).

## Modifying TurtleBot3 sources
The binary packages are installed. To change them, build the ROBOTIS humble sources in your own workspace; they overlay the
binaries:
```bash
mkdir -p /workspace/tb3_ws/src && cd /workspace/tb3_ws
vcs import src < ~/robotics-humble/turtlebot3.repos   # copy the file into the workspace first (the container sees /workspace)
rosdep install --from-paths src --ignore-src -y && colcon build --symlink-install
source install-humble/setup.bash
```

## Existing workspaces built in an older container
A workspace built elsewhere can be used where it was built, at the same path, for example one built at `/ws_slam`:
```bash
robotics   # a symlinked project (e.g. projects/turtlebot3-nav2-slam-rl -> ~/robotics/turtlebot3-nav2-slam-rl) is mounted at its host path
source /ws_slam/install/setup.bash
```
If the old container ran as root, its files are root-owned; add `--root` or change the ownership once on the host
(`sudo chown -R $USER: ~/path/to/ws_slam`), then rebuild with `colcon build` as your user.

## What was taken from the reference repository
`thd-research/ros2_turtlebot3` (branch `seminar`) is a teaching setup for TurtleBot3 SLAM on Humble. Kept as ideas:
- the package set (ROS desktop, Nav2, SLAM Toolbox, gazebo_ros_pkgs, gazebo_ros2_control, TurtleBot3, MoveIt and UR control
  packages, clang-format/flake8 tools) - all included in `robotics-humble`;
- building the ROBOTIS humble repositories from source in a workspace - now `~/robotics-humble/turtlebot3.repos`;
- `TURTLEBOT3_MODEL=burger` and sourcing Gazebo's `setup.sh`.

Not taken over, on purpose:
- copying `~/.ssh` into the Docker build context (exposes keys in image layers);
- `--privileged` with `-v /dev:/dev` (pass single devices with `--device` instead);
- running as root (creates root-owned files in the workspace), `apt-key` (deprecated);
- `ROS_DOMAIN_ID=30` on a shared network without `ROS_LOCALHOST_ONLY` (traffic reaches other users' robots).

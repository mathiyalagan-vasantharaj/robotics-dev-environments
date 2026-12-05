# ~/robotics-humble: main robotics development environment

Docker image `robotics-humble:latest`, container `robotics-humble` (Docker stores both; this folder only holds what
builds and runs them). ROS 2 Humble, RViz2, Gazebo Fortress (+ Classic 11 for TurtleBot3), TurtleBot3, UR5, MoveIt 2,
Nav2, SLAM Toolbox, Cartographer, MuJoCo 3.17.0, PyBullet 3.2.7, PyTorch (CUDA 12.6), colcon/rosdep, gdb.

| Command | |
|---|---|
| `robotics` (= `./run.sh`) | start the container if needed and open a shell; `exit` leaves it running |
| `robotics-stop` (= `./run.sh stop`) | stop it (container kept) |
| `./build.sh`, then `./run.sh recreate` | rebuild the image and use it (`TORCH_VARIANT=cpu\|none ./build.sh` for a smaller image) |

Inside: `~/robotics/projects` is `/workspace`. Files: `Dockerfile`, `environment.conf` (container settings),
`run.sh`, `build.sh`, `compose.yml` (optional Compose alternative), pip `constraints.txt` + `requirements-*.txt`,
`colcon-defaults.yaml`, `env-check.sh`, `turtlebot3.repos`. Source of these files: the Git repository
`~/robotics/projects/robotics-dev-environments` (edit there, then `./deploy.sh`).

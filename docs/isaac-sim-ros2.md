# Isaac Sim (native) and the ROS 2 containers

Isaac Sim stays a native install (`~/isaacsim`, 5.1.0 on the reference machine). It ships its own ROS 2 Humble
libraries (`exts/isaacsim.ros2.bridge/humble/`), so no ROS is needed on the host. Because the ROS containers use the
host network and host IPC, Isaac Sim and `robotics-humble` talk to each other directly over DDS.

## Settings that must match
| Variable | Value (containers) | Isaac Sim |
|---|---|---|
| `ROS_DOMAIN_ID` | `43` | export the same before starting Isaac Sim |
| `ROS_LOCALHOST_ONLY` | `1` | same (or set both to `0` for multi-machine setups) |
| `RMW_IMPLEMENTATION` | `rmw_fastrtps_cpp` | Isaac Sim's default; use the same |
| `ROS_DISTRO` | `humble` | selects the bundled Humble libraries |

## Start Isaac Sim with the ROS 2 bridge
```bash
export ROS_DISTRO=humble RMW_IMPLEMENTATION=rmw_fastrtps_cpp ROS_DOMAIN_ID=43 ROS_LOCALHOST_ONLY=1
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$HOME/isaacsim/exts/isaacsim.ros2.bridge/humble/lib"
~/isaacsim/isaac-sim.sh          # enable the "isaacsim.ros2.bridge" extension (enabled by default in 5.x)
```
Then in another terminal: `robotics-env robotics-humble` → `ros2 topic list` shows the topics published by the
Isaac Sim action graphs (e.g. `/clock`, `/tf`, camera and LiDAR topics), and RViz2 in the container can display them.

Standalone Python scripts: `~/isaacsim/python.sh my_script.py` with the same variables. The bundled `rclpy`
is in `exts/isaacsim.ros2.bridge/humble/rclpy` (add it to `PYTHONPATH` for plain rclpy use outside Kit).

## Checks
- GPU: `nvidia-smi` (driver 580, RTX 4050); `~/isaacsim/python.sh -c "import torch; print(torch.cuda.is_available())"` → `True`.
- Full compatibility report (opens a window): `~/isaacsim/isaac-sim.compatibility_check.sh`.
- ROS 2 link without starting the full app: publish from `~/isaacsim/python.sh` with the bundled rclpy (variables
  above plus `PYTHONPATH=$HOME/isaacsim/exts/isaacsim.ros2.bridge/humble/rclpy`) and run
  `ros2 topic echo` in `robotics-env robotics-humble`. This was verified on the reference machine.

## Why not Isaac Sim in Docker
The NGC container (`nvcr.io/nvidia/isaac-sim`) needs the NVIDIA Container Toolkit and ~20 GB more disk, and duplicates a
working install. Use it only for headless or cloud runs. Isaac Lab, if needed, installs into Isaac Sim's own Python
(`~/isaacsim/python.sh -m pip …`) or a conda env pointing at it, not into the ROS containers.

## Project files
Keep Isaac Sim scenes, scripts and extensions in a project under `~/robotics/projects/`, not inside `~/isaacsim`;
the installation then stays replaceable. Caches (`~/.cache/ov`, `~/isaacsim/kit/cache`) can be cleared with
`~/isaacsim/clear_caches.sh`.

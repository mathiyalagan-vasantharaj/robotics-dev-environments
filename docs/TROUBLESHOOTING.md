# Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `ros2 topic list` shows no `/fmu/...` topics | XRCE agent not running, or PX4 participant not localhost-only, or domain mismatch | start `MicroXRCEAgent udp4 -p 8888`; image sets `PX4_PARAM_UXRCE_DDS_PTCFG=1`; check `px4-uxrce_dds_client status` ("Localhost only: yes") and that `ROS_DOMAIN_ID` is equal in both containers (PX4 copies it into `UXRCE_DDS_DOM_ID`) |
| `/fmu/out/vehicle_status` not found | topics are versioned in PX4 v1.18 | `ros2 topic list \| grep vehicle_status` → `vehicle_status_v4` |
| `Could not determine the type for the passed topic` | px4_msgs not sourced | `source /workspace/px4_ros2_ws/install-humble/setup.bash` (build it first) |
| PX4 refuses to arm: "No connection to the GCS" | v1.18 data-link check | connect QGroundControl, or for simulation only `PX4_PARAM_NAV_DLL_ACT=0` |
| Topics invisible between containers / Isaac Sim | `ROS_DOMAIN_ID`, `ROS_LOCALHOST_ONLY` or RMW differ; container without `--network host --ipc host` | use the launcher/Compose; Isaac Sim: export the four variables in [isaac-sim-ros2.md](isaac-sim-ros2.md) |
| `ros2 topic list` hangs or errors `!rclpy.ok()` | stale ROS 2 daemon | `ros2 daemon stop` or use `--no-daemon` |
| Isaac Sim publishes nothing in a standalone script | OmniGraph only runs on app updates | `world.step(render=True)` or `simulation_app.update()` |
| Fortress and Harmonic topics mixed up | both on the host network | the images set different `GZ_PARTITION`/`IGN_PARTITION`; keep them |
| `ImportError: numpy.core.multiarray failed to import` / cv_bridge crash | numpy 2.x installed | inside robotics-humble use pip normally (`PIP_CONSTRAINT` pins numpy); remove `~/.local/lib/python3.10/site-packages/numpy*` if installed with constraints disabled |
| colcon: `setuptools ... incompatible` | setuptools ≥ 80 | same constraint mechanism; `pip install --user "setuptools<80"` |
| `image ... not built` | image missing | `~/robotics-humble/build.sh` or `~/px4-sitl/build.sh` |
| `a container named ... exists but was not created by this script` | a container with that name was made by Compose or by hand | remove it (`docker rm -f <name>`) or keep using Compose |
| Container ignores changed settings | settings apply when the container is created | `run.sh recreate` |
| Symlinked project empty inside the container | target outside the workspace | the launcher mounts top-level symlink targets; deeper symlinks need `--workspace <target>` |
| PX4 build tries `git submodule update` | host checkout lacks submodules | run `git submodule update --init --recursive` on the host (`GIT_SUBMODULES_ARE_EVIL=1` blocks it in the container) |
| `fatal: invalid reference: 2.12.x` when building the XRCE agent | upstream deleted the superbuild branch | build against system Fast DDS (`UAGENT_USE_SYSTEM_FASTDDS=ON`, as in `px4-sitl/Dockerfile`) |
| GUI: `cannot open display` | X access | `run.sh (it grants X access automatically)`; `echo $DISPLAY` |
| GUI black or slow, VRAM full | 6 GB shared by Isaac Sim / Gazebo / training | run one heavy GPU program at a time; headless modes; see [gpu-and-gui.md](gpu-and-gui.md) |
| `torch.cuda.is_available()` False | started without `--gpu` | `robotics` |
| Disk filling up | old dated image tags, PX4 build volume | `docker images`; remove old tags explicitly; `docker volume rm robotics-px4-build` only resets the container PX4 build |

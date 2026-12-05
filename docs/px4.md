# PX4 SITL, Micro XRCE-DDS and ROS 2

The PX4 source tree stays on the host (your branches, board configs and submodules). `robotics-env px4-sitl` mounts it at
`/px4` and puts the container's `build/` folder into the named volume `robotics-px4-build`, so a container build never
overwrites the host's `build/` and the host tree is otherwise only read. `GIT_SUBMODULES_ARE_EVIL=1` stops the PX4 build
from running `git submodule update` in your checkout; initialise submodules on the host (`git submodule update --init --recursive`).

```bash
export PX4_DIR=~/PX4-Autopilot          # default: ~/robotics/simulators/px4-autopilot
robotics-env start px4-sitl
robotics-env shell px4-sitl
make px4_sitl                            # first build: a few minutes; ccache volume makes rebuilds fast
HEADLESS=1 make px4_sitl gz_x500         # SITL with Gazebo Harmonic (omit HEADLESS for the GUI; run scripts/x11-allow.sh)
```

## ROS 2 (Micro XRCE-DDS)
Versions (PX4 v1.18 docs, `middleware/uxrce_dds.md`, Humble row): Fast DDS 2.6.x, **Agent v2.4.2**, PX4 built without
`UXRCE_DDS_CLIENT_USE_DDS_V3`. The image builds Agent v2.4.2 against ROS 2 Humble's own Fast DDS 2.6 (its superbuild
branch `2.12.x` no longer exists upstream). The host's `~/Micro-XRCE-DDS-Agent` is **v3.0.1** (the DDS v3 series for
Lyrical/Rolling) and is not used with Humble.

```bash
robotics-env shell px4-sitl
MicroXRCEAgent udp4 -p 8888 &            # PX4's uxrce_dds_client connects automatically
HEADLESS=1 make px4_sitl gz_x500
ros2 topic list | grep fmu               # ~69 topics; also visible from robotics-humble (domain 43)
```
- `UXRCE_DDS_DOM_ID` follows `ROS_DOMAIN_ID` automatically (PX4 SITL startup script).
- The image sets `PX4_PARAM_UXRCE_DDS_PTCFG=1` (localhost-only participant). The agent uses Fast DDS directly and ignores
  `ROS_LOCALHOST_ONLY`; without this it announces itself on the LAN and localhost-only ROS 2 nodes never see `/fmu`.
  For multi-machine ROS 2 set both `ROS_LOCALHOST_ONLY=0` and `PX4_PARAM_UXRCE_DDS_PTCFG=0` (`robotics-env -e ...`).
- Topics are versioned in v1.18: `/fmu/out/vehicle_status_v4`, `/fmu/out/vehicle_local_position_v1`, ...
- Message types: `~/robotics/workspaces/px4_ros2_ws` (px4_msgs `release/1.18`, synced from the host PX4 tree with
  `sync-px4-msgs.sh`). Build it once with `colcon build` in either environment; `source /workspaces/px4_ros2_ws/install-humble/setup.bash`.
- Arming without a ground station: PX4 v1.18 refuses ("No connection to the GCS") unless QGroundControl is connected or
  `NAV_DLL_ACT=0` (`PX4_PARAM_NAV_DLL_ACT=0` for one run; simulation only).

## MAVLink and QGroundControl
- QGroundControl runs natively (AppImage) and connects to SITL automatically on UDP 14550 (host network).
- In the container: `mavproxy.py --master udp:127.0.0.1:14550` or `pymavlink` scripts.
- MAVSDK: `pip install --user mavsdk` inside the container, or use it natively.

## Real hardware
`robotics-env --device /dev/ttyACM0 px4-sitl` gives the container a flight controller or telemetry radio; uploading firmware
(`make px4_fmu-v6x_default upload`) also works from there.

## Native PX4 builds
The host toolchain (from `Tools/setup/ubuntu.sh`) can stay; host builds keep using `~/PX4-Autopilot/build`. Use one or the
other for a given target to avoid confusion, the container is the reproducible one.

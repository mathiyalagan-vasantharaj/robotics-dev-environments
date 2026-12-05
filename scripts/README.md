# scripts

| Script | Purpose |
|---|---|
| `robotics-env.sh` | Launcher: `list`, `status`, `[--gpu] [-e VAR=value] enter <env>`, `start`/`shell`/`stop`/`recreate <env>`, throw-away `<env> [command]` for `robotics-humble` and `px4-sitl` (no Compose needed; `--help`) |
| `build.sh` | Build `robotics-humble:latest` and `px4-sitl:latest` (or one of them); `TORCH_VARIANT=cpu\|none` for a smaller robotics-humble |
| `install-commands.sh` | Install `robotics`, `px4`, `robotics-stop`, `px4-stop` and `robotics-env` into `~/.local/bin` |
| `build-jazzy.sh` | Optional: ROS 2 Jazzy images (not used on the reference machine) |
| `env-check.sh` | Versions, GPU and display inside a container (installed as `env-check` in every image) |
| `x11-allow.sh` | Allow containers running as your user to use the X11 display |
| `workstation-check.sh` | Read-only health check: kept images, environment images, workspace symlinks, Git state, archive checksums, disk. Exits 1 if a preservation check fails |

Build scripts only create or retag images; no script removes images, containers or volumes. The launcher only stops
containers it created (label `org.robotics.launcher=robotics-env`).

Tests (`../tests`): `smoke-test-robotics-humble.sh`, `smoke-test-px4-sitl.sh` (needs the PX4 source and
`~/robotics/workspaces/px4_ros2_ws`), `smoke-test-isaac-ros2.sh` (native Isaac Sim), `check-dockerfiles.py`.

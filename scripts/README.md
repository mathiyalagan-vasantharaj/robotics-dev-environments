# scripts

| Script | Purpose |
|---|---|
| `workstation-check.sh` | Read-only health check: environment folders, images, workspace symlinks, Git state, archive checksums, disk. Exits 1 if a check fails |

Environment scripts live in each environment folder (`robotics-humble/`, `px4-sitl/`): `run.sh` (enter, start, exec,
stop, recreate, status) and `build.sh`. `../deploy.sh` copies the folders to `~` and installs `robotics`, `px4`,
`robotics-stop`, `px4-stop`. No script removes images or volumes; `run.sh` only stops or recreates the container it
created (label `org.robotics.launcher=robotics-env`).

Tests (`../tests`): `smoke-test-robotics-humble.sh`, `smoke-test-px4-sitl.sh` (needs `~/PX4-Autopilot` and
`~/robotics/projects/px4_ros2_ws`), `smoke-test-isaac-ros2.sh` (native Isaac Sim), `check-dockerfiles.py`.

# Humble environment (legacy, frozen)

These files are the original ROS 2 Humble Docker setup, moved here unchanged with `git mv` (history is preserved: `git log --follow <file>`).

| Folder | Image | Container | ROS_DOMAIN_ID | Contents |
|---|---|---|---|---|
| `ros_adv/` | `ros_adv_humble` | `ros_adv_container` | 30 | Humble desktop, Gazebo Classic 11, Nav2, slam_toolbox, Cartographer, robot_localization |
| `ros_sim/` | `ros_sim_humble` | `ros_sim_container` | 31 | Humble desktop, Gazebo Classic 11, MoveIt 2, ros2_control, PyBullet |

## ⚠️ Status: frozen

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
- New work goes into [`../jazzy/`](../jazzy/) and [`../../python-sims/`](../../python-sims/).

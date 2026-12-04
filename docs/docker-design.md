# Docker Design

> **Historical design document (2026-12-04, Jazzy-centred).** Current decisions: ROS 2 Humble is the maintained distribution and Jazzy is optional. See [`workstation-layout.md`](workstation-layout.md).

- **Status:** Implemented for the headless use case (2026-12-04): all images built and smoke-tested. GUI/GPU operation and the NVIDIA Container Toolkit are not yet tested.
- **Companion documents:** [`architecture.md`](architecture.md), [`compatibility-matrix.md`](compatibility-matrix.md)

## 1. Concepts in one paragraph each (for learning)

- **Image:** a read-only, layered filesystem plus metadata. Each Dockerfile instruction adds a layer. Layers are content-addressed (sha256), so two images with an identical parent layer store it **once**. That is the real meaning of "sharing layers".
- **Container:** a running (or stopped) instance of an image, with one extra *writable* layer. Anything written there **dies with the container**. An audit of the legacy setup found 7.4 GB living in such a layer; this design prevents that.
- **Bind mount:** a host folder that appears inside the container (`${ROBOTICS_ROOT}/... → /workspace`). Use it for **source code and data you own**.
- **Named volume:** Docker-managed storage that survives container removal. Use it for **caches and build outputs** you can regenerate.
- **Compose:** a YAML file that records *how* to run containers (mounts, GPU, environment), so you never retype long `docker run` commands.
- **Buildx/BuildKit:** the modern build engine. It gives better caching, secret mounts (never bake credentials in) and multi-stage builds.

## 2. Image hierarchy

```
ros:jazzy-ros-base@sha256:…   (official, Ubuntu 24.04, ROS 2 Jazzy)
└── robotics-ros-jazzy-base         + dev tools, ros2_control, MoveIt 2, UR description/MoveIt config, non-root user
    ├── robotics-ros-jazzy-gazebo        + Gazebo Harmonic (ros_gz), gz_ros2_control, ur_simulation_gz
    └── (optional, only if a task needs it)
        ├── robotics-mujoco-ros    + mujoco_ros2_control (bundled MuJoCo 3.12)
        └── robotics-pybullet-ros  + PyBullet built from source (Python 3.12)

python:3.11-slim-bookworm@sha256:…   (official, Debian 12)
└── robotics-python-base       + numpy, scipy, pandas, matplotlib, pyyaml, psutil, pynvml, GL/EGL/GLFW libs, non-root user
    ├── robotics-mujoco        + mujoco==3.17.0 (+ mediapy/imageio for video)
    └── robotics-pybullet      + pybullet==3.2.7
```

Why two families instead of one common base:
- A single base containing ROS would add ≈2–3 GB (estimate) to the MuJoCo and PyBullet images, which mostly don't use ROS. It would also force Python 3.12, where PyBullet has no wheels.
- Sharing happens **only where dependencies genuinely overlap**: the ROS stack for the Gazebo and ROS variants, the scientific Python stack for MuJoCo and PyBullet.

`robotics-ros-jazzy-base` is justified because it is the parent of `robotics-ros-jazzy-gazebo` and of the optional ROS variants. It is also usable alone as `robotics-ros-jazzy-dev` for MoveIt/ros2_control work that needs no simulator, e.g. planning against `mock_components`.

## 3. Naming and tagging (no collisions with existing names, checked against the existing images)

| Image | Tag scheme | Example | Container (dev) |
|---|---|---|---|
| `robotics-ros-jazzy-base` | `<ros>-<yyyymmdd>` | `jazzy-20261210` | `robotics-ros-jazzy-dev` |
| `robotics-ros-jazzy-gazebo` | `<ros>-<gz>-<yyyymmdd>` | `jazzy-harmonic-20261210` | `robotics-gazebo-sim` |
| `robotics-python-base` | `py<ver>-<yyyymmdd>` | `py3.11-20261210` | — |
| `robotics-mujoco` | `<mujoco>-<yyyymmdd>` | `3.17.0-20261210` | `robotics-mujoco-sim` |
| `robotics-pybullet` | `<pybullet>-<yyyymmdd>` | `3.2.7-20261210` | `robotics-pybullet-sim` |

- Each image also gets a moving `:latest`, used only by Compose for convenience.
- **Experiment records store the immutable image ID (sha256)**, never `latest`.
- OCI labels in every image: `org.opencontainers.image.source` (repo URL), `.revision` (git commit), `.version`, `.created`.

## 4. Runtime design (Compose)

One `compose.yaml` in `robotics-dev-environments/` with **profiles**. A profile is a named group, and services start only when their profile is requested. This enforces "one heavy simulator at a time" by default.

```yaml
# DRAFT — illustrates the design; final file written and tested when the images are built
x-common: &common
  user: "${UID}:${GID}"                 # run as you → no more root-owned files
  init: true                            # proper signal handling / zombie reaping
  network_mode: host                    # DDS discovery with host-side tools (Isaac, RViz) — see §6
  ipc: host                             # Fast DDS shared-memory transport between processes
  stdin_open: true
  tty: true
  environment:
    DISPLAY: ${DISPLAY}
    NVIDIA_DRIVER_CAPABILITIES: all     # graphics + display + compute + utility
    __NV_PRIME_RENDER_OFFLOAD: "1"
    __GLX_VENDOR_LIBRARY_NAME: nvidia
  volumes:
    - /tmp/.X11-unix:/tmp/.X11-unix:ro
    - ${ROBOTICS_ROOT}/projects/ur5-multi-simulator-benchmark:/workspace        # source (bind)
    - ${ROBOTICS_ROOT}/datasets:/datasets:ro                           # data (bind, read-only)
  gpus: all                             # requires NVIDIA Container Toolkit

x-ros: &ros
  ROS_DOMAIN_ID: "42"                    # legacy uses 30/31
  ROS_AUTOMATIC_DISCOVERY_RANGE: LOCALHOST
  RMW_IMPLEMENTATION: rmw_fastrtps_cpp

services:
  gazebo:
    <<: *common
    profiles: [gazebo]
    image: robotics-ros-jazzy-gazebo:latest
    container_name: robotics-gazebo-sim
    environment: { <<: [*ros] }          # merged with common env in final file
    volumes:
      - robotics-colcon-jazzy:/workspace_build   # build/install/log kept out of the source tree
      - robotics-gz-cache:/home/dev/.gz           # Gazebo Fuel model cache
  mujoco:
    <<: *common
    profiles: [mujoco]
    image: robotics-mujoco:latest
    container_name: robotics-mujoco-sim
    environment: { MUJOCO_GL: egl }      # switch to glfw for the interactive viewer
  pybullet:
    <<: *common
    profiles: [pybullet]
    image: robotics-pybullet:latest
    container_name: robotics-pybullet-sim
  ros2:
    <<: *common
    profiles: [ros2]
    image: robotics-ros-jazzy-base:latest
    container_name: robotics-ros-jazzy-dev

volumes: { robotics-colcon-jazzy: {}, robotics-gz-cache: {} }
```

Typical use:

```bash
docker compose --profile mujoco run --rm mujoco python3 -m tasks.task_05.run --config experiments/configurations/t05_mujoco.yaml
docker compose --profile gazebo up -d gazebo && docker compose exec gazebo bash
```

- `run --rm` gives a throw-away container: nothing important ever lives in the writable layer.
- Long-lived dev containers (`up -d`) are fine, because everything valuable is in bind mounts or named volumes.

### Health checks

These are dev shells, not services, so a Docker `HEALTHCHECK` has little meaning there. Instead, each image ships an **`env-check`** command that the validation stage uses. It checks the simulator import and version, GPU visibility (`nvidia-smi`, EGL device), display access, and for ROS images `ros2 doctor` plus the presence of key packages. A real `HEALTHCHECK` is added only for long-running headless services, if any appear later (e.g. a Gazebo server for batch runs).

## 5. Reproducibility and version pinning

| Layer | Pinning method | Why |
|---|---|---|
| Base images | `FROM image@sha256:<digest>` (tag kept as a comment) | Tags move; digests don't |
| ROS apt packages | Install from a **dated `snapshots.ros.org/jazzy/<date>/` mirror** (snapshots verified to exist, latest 2026-11-16), selected with build-arg `ROS_SNAPSHOT_DATE` | `packages.ros.org` keeps only the newest version, so `apt install pkg=version` breaks after a sync. Snapshots don't |
| Ubuntu / Debian apt | Accept the base image's frozen state, plus record versions | Full Ubuntu snapshot pinning is possible later (snapshot.ubuntu.com), but adds complexity |
| pip packages | `requirements.lock` with exact versions **and hashes** (`pip install --require-hashes`), generated with `pip-compile` | Prevents silent upgrades and tampered downloads |
| Build record | Each image writes `/opt/robotics/manifest/{dpkg.txt, pip-freeze.txt, build-info.json}` | You can prove exactly what an experiment ran on |
| Documentation | `docs/versions.md` in the repo, regenerated from the manifests | Human-readable version table for reports |

## 6. Networking decision

| Option | Pros | Cons |
|---|---|---|
| **`network_mode: host`** (chosen) | DDS discovery works with host-side Isaac Sim and RViz; simplest; matches legacy behaviour | No network isolation |
| Bridge network | Isolation | DDS multicast discovery across the Docker bridge needs extra configuration (discovery server / static peers); Isaac on the host becomes harder to reach |

Containment comes from `ROS_DOMAIN_ID=42` and `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST` (a Jazzy feature), which keep ROS traffic on this machine and separate from legacy domains 30 and 31. The MuJoCo and PyBullet services don't need ROS; host networking is kept for them only for X11 simplicity and could be dropped.

## 7. Security rules (from the legacy-setup audit)

1. **Containers run as your UID/GID, never as root**, and are **not `--privileged`**. Devices are added explicitly only when needed (e.g. `/dev/dri`, a USB serial device for real hardware).
2. **No credentials in build contexts or images.** Every repo gets a `.dockerignore` and `.gitignore` covering `.ssh/`, `id_*`, `*.pem`, `.env`, `.netrc` and `.git-credentials`. Builds that need private repos use BuildKit `RUN --mount=type=ssh` (the key is forwarded, never copied).
3. **No `~` or `/dev` mounts.** Only the specific project folders are mounted.
4. **X11 access is granted per user** (`xhost +SI:localuser:$USER`), not to every local process.
5. **No helper script ever runs `docker rm -f`** on a container that has not been checked for unique data.
6. Images are **never pushed** to a registry without your explicit decision. If they ever are, use a private registry (e.g. GHCR private).

## 8. Size estimates (to confirm when the images are built)

| Image | Estimate | Note |
|---|---|---|
| `robotics-ros-jazzy-base` | 2.5–3.5 GB | ROS base + MoveIt + ros2_control + UR |
| `robotics-ros-jazzy-gazebo` | +1–2 GB | Harmonic vendor packages + ros_gz |
| `robotics-python-base` | 0.4–0.6 GB | slim Python + science stack + GL |
| `robotics-mujoco` | +0.1 GB | wheel only |
| `robotics-pybullet` | +0.1 GB | wheel only |
| **Total on disk** | **≈ 4.5–6.5 GB** | Shared layers counted once; ≈ 300 GB free on the reference machine (2026-12) |

## 9. Build order (one at a time, validate before the next)

1. Host prerequisites (approval): `docker-compose-v2`, `docker-buildx`, NVIDIA Container Toolkit. Then verify the GPU in a CUDA base container.
2. `robotics-python-base` → `robotics-pybullet` → validate. This is the smallest, fastest feedback loop for learning the workflow.
3. `robotics-mujoco` → validate (GUI and EGL headless).
4. `robotics-ros-jazzy-base` → validate (`ros2 doctor`, MoveIt with mock hardware, UR5 description loads).
5. `robotics-ros-jazzy-gazebo` → validate (Harmonic GUI and headless, `ur_simulation_gz` UR5 launch, joint commands).
6. Legacy Humble images and containers are **not** retired (project decision). Cleanup only considers clearly obsolete items such as `hello-world`.

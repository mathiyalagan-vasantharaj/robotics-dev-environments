# Architecture: Robotics Development Environments

> **Historical design document (2026-12-04, Jazzy-centred).** Current decisions: ROS 2 Humble is the maintained distribution and Jazzy is optional. See [`workstation-layout.md`](workstation-layout.md).

- **Status:** Planned, not yet implemented. This document describes the intended design; nothing in it has been built or validated yet.
- **Date:** 2026-12-04
- **Evidence:** [`compatibility-matrix.md`](compatibility-matrix.md) (versions, dates, sources). Machine-specific figures refer to the reference development machine described there.
- **Docker details:** [`docker-design.md`](docker-design.md).

---

## 1. Goals and constraints

| Goal | Constraint that shapes the design |
|---|---|
| Reproducible environments for Gazebo, MuJoCo, PyBullet (+ Isaac Sim) | Host stays on Ubuntu 22.04. The existing Isaac Sim 5.1 stays untouched |
| ROS 2 / MoveIt 2 / ros2_control where they add value | ROS must be **optional**, not forced on every experiment |
| Fair UR5 multi-simulator benchmark | Same robot model, same metrics, the same machine state (CPU governor, one simulator at a time) |
| Long-lived: a multi-year project | Pick supported releases with end of support ≥ 2028 |
| 6 GB VRAM laptop GPU (reference development machine) | Run one heavy simulator at a time. Headless runs for batch experiments |
| Maintainable by one person | Each layer should be simple enough to understand and rebuild |

## 2. Decision summary

| # | Decision | Recommendation | Status |
|---|---|---|---|
| D1 | ROS 2 distribution for new work | **ROS 2 Jazzy** (LTS to May 2029) | proposed |
| D2 | Gazebo version | **Gazebo Harmonic** (LTS to May 2029; the official Jazzy pairing ✅) | proposed |
| D3 | Where simulators run | Gazebo / MuJoCo / PyBullet **in Docker**; Isaac Sim **on the host** | proposed |
| D4 | Python base for MuJoCo and PyBullet | **Python 3.11** (`python:3.11-slim-bookworm`), no ROS | proposed |
| D5 | MuJoCo version | Pin **3.17.0** for the benchmark; evaluate 4.x later on a branch | proposed |
| D6 | PyBullet version | Pin **3.2.7** (latest; no newer exists) | proposed |
| D7 | ROS integration for MuJoCo / PyBullet | Optional, as separate *variants* built on the ROS base image, only when a task needs it | proposed |
| D8 | Docker packaging | **Keep Ubuntu `docker.io`** and add Ubuntu's `docker-compose-v2` + `docker-buildx` | proposed |
| D9 | GPU in containers | **NVIDIA Container Toolkit** (host) + Compose GPU reservation | proposed |
| D10 | Legacy Humble environments | **Keep fully intact permanently** as the legacy/stable environment (project decision) | **decided** |

## 3. D1 + D2: ROS 2 Jazzy + Gazebo Harmonic

### What we are choosing

ROS 2 is the middleware (communication framework). A *distribution* is a frozen, tested set of ROS packages. Gazebo is a physics simulator that talks to ROS through `ros_gz` (topic and service bridge) and `gz_ros2_control` (makes simulated joints look like real hardware to ros2_control and MoveIt).

### Options compared (facts from the compatibility matrix)

| Criterion | Humble + Fortress | **Jazzy + Harmonic** | Lyrical + Jetty |
|---|---|---|---|
| End of support | May 2027 (both) — **≈5 months left** | **May 2029** (both) | ≈May 2031 / May 2031 |
| Official pairing | ✅ | ✅ | ✅ |
| Container base | Ubuntu 22.04 | Ubuntu 24.04 | Ubuntu 26.04 |
| Binaries: MoveIt / UR / ur_simulation_gz / gz_ros2_control / mujoco_ros2_control | all ✅ | all ✅ | all ✅ |
| Maturity | very mature | mature (2.5 years) | **new** (6 months); index last rebuilt 2026-09-30 |
| Isaac Sim 5.1 ROS bridge | internal Humble (used on 22.04) | internal Jazzy libs exist but load only on 24.04 hosts; Humble ↔ Jazzy over DDS must be tested | **not supported** by Isaac 5.1 |
| Reuse of existing code | highest | medium (see migration cost) | lowest |
| Community material | most | large | still small |
| Python in container | 3.10 | 3.12 | 3.13+ |

### Why Jazzy + Harmonic

1. **Lifetime.** Humble and Fortress both end in May 2027, which falls within the project's planned lifetime. Jazzy and Harmonic run to May 2029.
2. **It is the officially recommended pairing**, and **every package the benchmark needs is published as a binary**: MoveIt 2.12.4, UR driver 3.10.0, ur_simulation_gz 2.6.0, gz_ros2_control 1.2.20, mujoco_ros2_control 0.1.4.
3. **Lyrical + Jetty is attractive** (support to 2031), but it is 6 months old. Its packages are rebuilt less often, Isaac Sim 5.1 cannot bridge to it, and tutorials and answers are scarce. The cost of being an early adopter would fall on this project while the benchmark is being built. **Revisit Lyrical in 2027–2028**: the Docker design makes that a new image, not a reinstall.
4. **The host OS does not matter for this choice.** A container brings its own Ubuntu 24.04 userspace and only shares the host *kernel* (6.8) and the *NVIDIA driver*. That is why you can run Jazzy on a 22.04 laptop without upgrading it.

### Disadvantages, stated honestly

- **Migration cost for existing Humble code (estimate):**
  - Gazebo **Classic** → Harmonic is the biggest change. `spawn_entity.py` becomes `ros_gz_sim create`, Classic plugins and `/gazebo/*` services disappear, and SDF worlds and models need review.
  - `ur_simulation_gz` renamed the `prefix` launch argument to `tf_prefix`.
  - UR driver 2.x → 3.x.
  - MoveIt 2.5 → 2.12. The C++ `MoveGroupInterface` stays largely compatible.
  - Existing **PyBullet** planners need **no** ROS changes.
- Isaac Sim 5.1 (Humble internally) ↔ Jazzy containers communicate over DDS. This cross-distribution case is **not officially guaranteed** and is an item for the validation stage. Isaac is an optional extension of the benchmark, so this risk is contained.
- PyBullet has no wheel for Python 3.12. This only matters if you ever want PyBullet *inside* the Jazzy image (see D7).

### Alternative rejected, and why

- **Humble + Fortress:** least effort today, but it expires in 5 months. The existing Humble images keep working for legacy projects. Building *new* infrastructure on it would mean a forced migration in 2027.
- **Kilted + Ionic:** both reach end of life this month.

## 4. D3: What runs where

```mermaid
flowchart TB
  subgraph HOST["Ubuntu 22.04 host (kernel 6.8)"]
    DRV["NVIDIA driver 580.196"]
    DOCKER["Docker Engine 29 + Compose v2 + Buildx<br/>+ NVIDIA Container Toolkit"]
    GIT["Git + Git LFS + gh · VS Code"]
    ISAAC["Isaac Sim 5.1 (host install)<br/>Python 3.11 · internal ROS 2 Humble bridge"]
    PX4["PX4 v1.18 + XRCE-DDS Agent (unchanged)"]
    X11["X11 display :1"]
  end
  subgraph IMG["Docker images (new)"]
    ROSB["robotics-ros-jazzy-base<br/>Ubuntu 24.04 · ROS 2 Jazzy · ros2_control · MoveIt 2 · UR description"]
    GZ["robotics-ros-jazzy-gazebo<br/>+ Gazebo Harmonic · ros_gz · gz_ros2_control · ur_simulation_gz"]
    PYB["robotics-python-base<br/>Debian 12 · Python 3.11 · numpy/scipy · GL/EGL"]
    MJ["robotics-mujoco<br/>+ MuJoCo 3.17.0"]
    PB["robotics-pybullet<br/>+ PyBullet 3.2.7"]
    ROSB --> GZ
    PYB --> MJ
    PYB --> PB
  end
  SRC["ROBOTICS_ROOT/projects/ur5-multi-simulator-benchmark (bind mount)"]
  DOCKER --> IMG
  DRV -. "GPU via toolkit" .-> GZ & MJ & PB
  SRC -. "/workspace" .-> GZ & MJ & PB
  SRC -. "PYTHONPATH" .-> ISAAC
  GZ <-. "DDS (ROS_DOMAIN_ID)" .-> ISAAC
```

| Component | Where | Why there |
|---|---|---|
| NVIDIA driver | Host only | A kernel module. Containers reuse it through the toolkit. **Never install a driver inside an image** |
| Docker, Git, VS Code | Host | Tools that manage everything else |
| **Isaac Sim 5.1** | **Host** (unchanged) | 18 GB, already working on the reference machine, bundles its own Python and ROS libraries. Containerising it would mean a second 18 GB+ download, which is out of scope |
| Gazebo + ROS 2 Jazzy | Container | Needs Ubuntu 24.04 userspace, which the host doesn't have |
| MuJoCo, PyBullet | Containers | Isolated, pinned Python stacks. Nothing touches the host Python |
| Benchmark source code | Host folder, bind-mounted | Edit in VS Code on the host and run in any container. Git stays on the host |

**Isaac Sim and the benchmark code:** run Isaac scripts with `<isaac-sim-root>/python.sh` and point `PYTHONPATH` at the repo's `common/` package. **Do not `pip install` into Isaac's Python.** That would modify the Isaac installation, which is out of scope.

## 5. D4–D7: MuJoCo and PyBullet environments

**D4: Python 3.11 base without ROS.** Python 3.11 is the only version where MuJoCo (3.17 and 4.x), PyBullet 3.2.7 and Isaac Sim's Python all install from prebuilt wheels (compatibility matrix §5). A slim Debian Python image keeps the images small (≈0.5–1 GB, estimate). Both images share one parent, `robotics-python-base` (Python + numpy/scipy/pandas/matplotlib/pyyaml/psutil + OpenGL/EGL libraries). That sharing is justified because these dependencies are genuinely common.

**D5: MuJoCo 3.17.0 pinned.** MuJoCo 4.x is a new major line with changed packaging (`mujoco-core` / `mujoco-studio`); 4.0.1 was released 2026-11-11 and 4.1.0 on 2026-12-01 (see the compatibility matrix). It is only weeks old. A benchmark needs a stable, documented engine version: 3.17.0 is the final 3.x release and is already in use on the reference development machine. Upgrading to 4.x later is a single version bump, done on a branch and re-validated.

**D6: PyBullet 3.2.7.** It is the newest release (Jan 2025). Note in benchmark reports that PyBullet is effectively in maintenance mode; that is relevant to a simulator comparison.

**D7: ROS integration is optional.**
- *MuJoCo + ROS:* `mujoco_ros2_control` (ros-controls, binary for Jazzy) lets MoveIt and ros2_control drive a MuJoCo model. It **bundles MuJoCo 3.12.0**, not 3.17.0. Any MuJoCo+ROS experiment must record that version separately; it is a fairness caveat.
- *PyBullet + ROS:* no maintained official bridge exists. If a task needs it, build a small adapter node in a `robotics-pybullet-ros` variant (Jazzy base, with PyBullet compiled from source for Python 3.12; build time ≈ minutes, untested).
- **Default:** use the native APIs for MuJoCo and PyBullet. Use ROS/MoveIt for Gazebo, and for any task where planning through MoveIt is the thing being compared.

## 6. D8: Docker packaging

| | Keep `docker.io` + Ubuntu `docker-compose-v2` 2.40.3 + `docker-buildx` 0.30.1 | Switch to Docker CE (docker.com) |
|---|---|---|
| Change size | add 2 packages | remove `docker.io`, add 5 packages and a new apt repo |
| Engine version | 29.1.3 (current) | latest |
| Risk to existing images and containers | none | low but non-zero (package swap around `/var/lib/docker`) |
| Updates | Ubuntu cadence (slower) | Docker cadence |
| NVIDIA toolkit | works (needs Docker ≥ 19.03) | works |

**Recommendation: keep `docker.io`.** It already gives a current engine, and Compose and Buildx are available from Ubuntu. Switching packages only to get faster updates isn't worth the risk to images you are still protecting. Revisit if a needed Compose or Buildx feature is missing.

## 7. D9: GPU, display and headless operation

| Mode | How | Used for |
|---|---|---|
| GPU compute + graphics in containers | NVIDIA Container Toolkit 1.20.2 → `gpus: all` + `NVIDIA_DRIVER_CAPABILITIES=all` in Compose | Gazebo rendering and sensors, MuJoCo/PyBullet GL |
| GUI on the laptop screen | X11 socket bind mount + `DISPLAY`; access granted only to your own UID (`xhost +SI:localuser:$USER`, narrower than the old `+local:docker`) | Interactive development |
| PRIME offload (hybrid graphics) | `__NV_PRIME_RENDER_OFFLOAD=1`, `__GLX_VENDOR_LIBRARY_NAME=nvidia` | Forces GUI rendering onto the NVIDIA GPU rather than the integrated GPU (reference machine: RTX 4050 Laptop + Intel iGPU) |
| Headless | MuJoCo `MUJOCO_GL=egl`; PyBullet `DIRECT` (+ EGL renderer plugin for cameras); Gazebo `gz sim -s --headless-rendering` | Batch benchmark runs (fair and repeatable) |

**One heavy simulator at a time:** Compose profiles start only the environment you ask for. Benchmark runs are headless and sequential.

## 8. D10: Coexistence with the legacy environments

> **Project decision (2026-12-04), binding:**
> - ROS 2 Humble + Gazebo remains the **legacy/stable environment** and is kept **fully intact**: no removal, upgrade, migration or rebuild of its images, containers or workspaces.
> - Jazzy + modern Gazebo is a **separate** environment for the UR5 benchmark, subject to validation.
> - Images, containers, dependencies and workspaces are separated **by ROS distribution**.
> - Cleanup work will therefore **not** propose retiring the Humble images. Only genuinely obsolete items (e.g. `hello-world`) remain candidates.
>
> See [`coexistence.md`](coexistence.md) for the separation table.


- New image and container names never collide (`robotics-*` vs `ros_*`, `slamn1`).
- New ROS containers use a different `ROS_DOMAIN_ID` (legacy: 30 and 31; new: 42) and Jazzy's `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`, so nothing cross-talks over the host network.
- Legacy `run.sh` scripts are **not** used. They start with `docker rm -f`.
- Legacy Humble images, containers and workspaces are **kept permanently** (project decision). No retirement is planned.

## 9. Benchmark architecture (overview; to be designed in detail with the task specifications)

```
ur5-multi-simulator-benchmark/
  common/            simulator-independent: robot spec, kinematics, planners, metrics, logging, config schema
  gazebo/ mujoco/ pybullet/ isaac/   one adapter per simulator implementing the same interface
  tasks/task_0N/     task logic written ONLY against the common interface
  experiments/       YAML configs → raw_data/ → processed_data/
```

- **One adapter interface.** Each simulator implements `load_robot`, `reset(seed)`, `step`, `get_joint_state`, `send_joint_command`, `get_contacts`, `sim_time` and `real_time_factor`. The task code is then *identical* across simulators, which is what makes the comparison fair.
- **One robot source.** The official `ur_description` UR5 xacro (in the Gazebo image) generates the URDF once. MuJoCo gets an MJCF converted from that same URDF.
  - Risk: MuJoCo doesn't load `.dae` visual meshes. Collision meshes are STL, which is fine.
  - MuJoCo Menagerie only provides a **UR5e**, not a UR5, so it is not a drop-in.
- **Machine state is part of the experiment record:** CPU governor, which simulator ran, GPU load. The `powersave` governor found on the reference machine must be switched to `performance` (or logged) for timing metrics.

## 10. Risks and open items

| Risk | Impact | Mitigation |
|---|---|---|
| Isaac (Humble internal) ↔ Jazzy DDS interop | Isaac + ROS experiments | Test during validation; Isaac is optional |
| Isaac Sim 5.1 is now "unsupported", and the GPU is below its minimum | Isaac stability | Keep scenes light; no upgrade without an explicit decision |
| MuJoCo ROS path uses MuJoCo 3.12 vs native 3.17 | Fairness | Record per experiment; prefer native |
| URDF → MJCF conversion details (meshes, inertias, joint damping) | Model equivalence | Model validation: compare FK, mass and inertia across simulators |
| ROS apt only keeps the newest package versions | Rebuild drift | Build from **snapshots.ros.org** dated snapshots + record a package manifest (docker-design §5) |
| The six task specifications are not yet defined | Benchmark design | Task specifications are written and approved before implementation |

## 11. What the image build stage will need on the host (each needs separate approval)

| Package | Source | Approx. size | Effect |
|---|---|---|---|
| `docker-compose-v2`, `docker-buildx` | Ubuntu jammy-updates | ≈ 100 MB (estimate) | Adds `docker compose` / `docker buildx` |
| `nvidia-container-toolkit` 1.20.x | NVIDIA apt repo (new apt source) | ≈ 10–20 MB (estimate) | Creates `/etc/docker/daemon.json` (runtime entry) and requires a Docker daemon restart. No running containers today |
| `git-lfs`, `gh` | Ubuntu / GitHub apt repo (Git tooling setup) | ≈ 30–50 MB | Git tooling |
| New images | built locally | ≈ 6–9 GB in total (estimate) | ≈ 300 GB free on the reference machine (2026-12) |

**Rollback:** uninstall the packages, remove the `nvidia` runtime entry from `daemon.json` (it doesn't exist today, so removing the file restores the current state), and remove the `robotics-*` images.

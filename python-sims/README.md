# Python simulator images

Simulators that do not need ROS, on `python:3.11-slim-bookworm`. **Built and smoke-tested** on the reference development machine (2026-12-04).

| Image | Contents | Tags |
|---|---|---|
| `robotics-python-base` | numpy, scipy, pandas, matplotlib, pyyaml, psutil, imageio; OpenGL / EGL / OSMesa / GLFW; ffmpeg; non-root user `dev` | `py3.11-<yyyymmdd>`, `latest` |
| `robotics-mujoco` | + MuJoCo 3.17.0 (headless rendering via OSMesa by default) | `3.17.0-<yyyymmdd>`, `latest` |
| `robotics-pybullet` | + PyBullet 3.2.7 | `3.2.7-<yyyymmdd>`, `latest` |
| `robotics-ur5-bench` | MuJoCo 3.17.0 + PyBullet 3.2.7 + pytest (benchmark runner) | `<yyyymmdd>`, `latest` |
| `robotics-gazebo-harmonic` | Ubuntu 22.04, Gazebo Harmonic gz-sim 8 Python API, no ROS | `8-<yyyymmdd>`, `latest` |
| `robotics-vision-rl` | + OpenCV, PyTorch CPU, Gymnasium, Stable-Baselines3 | `cpu-<yyyymmdd>`, `latest` |

- **Build:** `../scripts/build-python-sims.sh` (passes your UID/GID so files in bind mounts stay yours).
- **Test:** `../tests/smoke-test-python-sims.sh`.
- **Versions:** `requirements.txt` lists direct dependencies; `requirements.lock` records the exact versions resolved in the tested build.
- **Why Python 3.11:** PyBullet 3.2.7 publishes wheels only up to CPython 3.11.
- **GUI viewers:** run `../scripts/x11-allow.sh`, then add `-e DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix` and `-e MUJOCO_GL=glfw`. GPU access needs the NVIDIA Container Toolkit (not installed yet).

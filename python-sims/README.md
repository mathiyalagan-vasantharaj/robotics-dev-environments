# Python simulator images (planned)

Simulators that do not need ROS, on `python:3.11-slim-bookworm`:

- `robotics-python-base`: numpy, scipy, pandas, matplotlib, pyyaml, GL/EGL libraries, non-root user
- `robotics-mujoco`: MuJoCo 3.17.0
- `robotics-pybullet`: PyBullet 3.2.7

Python 3.11 is chosen because PyBullet 3.2.7 publishes wheels only up to CPython 3.11. Versions are pinned with hashes. Nothing here is built yet.

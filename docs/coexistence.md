# Coexistence of Humble and Jazzy

> **Historical design document (2026-12-04, Jazzy-centred).** Current decisions: ROS 2 Humble is the maintained distribution and Jazzy is optional. See [`workstation-layout.md`](workstation-layout.md).

| Aspect | Humble (legacy) | Jazzy (new) |
|---|---|---|
| Images | `ros_adv_humble`, `ros_sim_humble` (+ local snapshots): **untouched** | `robotics-ros-jazzy-base:jazzy-*`, `robotics-ros-jazzy-gazebo:jazzy-harmonic-*` |
| Containers | existing legacy containers: **untouched** | `robotics-*-dev`, Compose-managed |
| Workspaces | the original checkout's `ros_*_ws` folders | named Docker volumes + source under the new project folders |
| ROS_DOMAIN_ID | 30, 31 | 42, localhost-only discovery |
| Gazebo | Classic 11 | Harmonic |
| Host | no ROS installed on the host | same |

Shared, read-only: the host kernel, NVIDIA driver and Docker engine. The NVIDIA Container Toolkit (planned) only adds an optional runtime; legacy containers keep using the default `runc`.

Rule: no script in this repository removes, rebuilds or modifies a Humble image or container.

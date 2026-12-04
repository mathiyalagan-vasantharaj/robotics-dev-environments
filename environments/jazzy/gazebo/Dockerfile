# robotics-ros-jazzy-gazebo: robotics-ros-jazzy-base + Gazebo Harmonic + UR simulation.
# STATUS: draft, not yet built or validated.
ARG BASE_IMAGE=robotics-ros-jazzy-base:latest
FROM ${BASE_IMAGE}
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-jazzy-ros-gz ros-jazzy-gz-ros2-control ros-jazzy-ur-simulation-gz \
    && rm -rf /var/lib/apt/lists/* \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt
LABEL org.opencontainers.image.title="robotics-ros-jazzy-gazebo"
USER dev

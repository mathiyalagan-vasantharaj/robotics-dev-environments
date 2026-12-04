# robotics-ros-humble-gazebo: robotics-ros-humble-base + Gazebo Fortress (the Gazebo release paired with
# Humble) + ign_ros2_control + UR simulation.
ARG BASE_IMAGE=robotics-ros-humble-base:latest
FROM ${BASE_IMAGE}
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-ros-gz ros-humble-ign-ros2-control ros-humble-ur-simulation-gz \
    && rm -rf /var/lib/apt/lists/* \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt
# Owned by dev so that a named volume mounted here (model cache) is writable.
RUN install -d -o dev -g dev /home/dev/.ignition
LABEL org.opencontainers.image.title="robotics-ros-humble-gazebo"
USER dev

# robotics-ros-humble-gazebo: robotics-ros-humble-base + Gazebo Fortress (the Gazebo release paired with
# Humble) + ign_ros2_control + UR simulation + PyBullet 3.2.7.
ARG BASE_IMAGE=robotics-ros-humble-base:latest
FROM ${BASE_IMAGE}
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-ros-gz ros-humble-ign-ros2-control ros-humble-ur-simulation-gz \
    && rm -rf /var/lib/apt/lists/* \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt
# PyBullet (pinned, as in the earlier UR5 path-planning setup): scripts that load ROS-packaged UR meshes.
RUN apt-get update && apt-get install -y --no-install-recommends python3-pip \
    && pip3 install --no-cache-dir pybullet==3.2.7 \
    && rm -rf /var/lib/apt/lists/*
# Owned by dev so that a named volume mounted here (model cache) is writable.
RUN install -d -o dev -g dev /home/dev/.ignition
LABEL org.opencontainers.image.title="robotics-ros-humble-gazebo"
USER dev

# robotics-ros-humble-nav: robotics-ros-humble-base + mobile robotics: Nav2, SLAM Toolbox, Cartographer,
# robot_localization, TurtleBot3 (binary packages) and Gazebo Classic 11 through gazebo_ros_pkgs, which is
# what the Humble TurtleBot3 simulations use. Replaces the legacy ros_adv_humble image.
ARG BASE_IMAGE=robotics-ros-humble-base:latest
FROM ${BASE_IMAGE}
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-navigation2 ros-humble-nav2-bringup ros-humble-slam-toolbox \
        ros-humble-cartographer ros-humble-cartographer-ros ros-humble-robot-localization \
        ros-humble-gazebo-ros-pkgs ros-humble-turtlebot3 ros-humble-turtlebot3-simulations \
        ros-humble-turtlebot3-msgs ros-humble-teleop-twist-keyboard \
    && rm -rf /var/lib/apt/lists/* \
    && echo '[ -f /usr/share/gazebo/setup.sh ] && . /usr/share/gazebo/setup.sh' >> /etc/bash.bashrc \
    && install -d -o dev -g dev /home/dev/.gazebo \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt
ENV TURTLEBOT3_MODEL=burger
LABEL org.opencontainers.image.title="robotics-ros-humble-nav"
USER dev

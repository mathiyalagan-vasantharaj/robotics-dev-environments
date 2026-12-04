# robotics-ros-humble-base: ROS 2 Humble + MoveIt 2 + ros2_control + UR description, non-root user.
# New, reusable image; the legacy Humble images (ros_adv_humble, ros_sim_humble, ...) are not used or changed.
ARG ROS_BASE_IMAGE=ros:humble
FROM ${ROS_BASE_IMAGE}

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
ARG WITH_NAV=0
ENV DEBIAN_FRONTEND=noninteractive ROS_DOMAIN_ID=43 ROS_LOCALHOST_ONLY=1 \
    COLCON_DEFAULTS_FILE=/opt/robotics/colcon-defaults.yaml COLCON_LOG_PATH=log-humble

RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-moveit ros-humble-ros2-control ros-humble-ros2-controllers \
        ros-humble-xacro ros-humble-robot-state-publisher ros-humble-joint-state-publisher \
        ros-humble-tf2-tools ros-humble-rviz2 ros-humble-ur-description ros-humble-ur-moveit-config \
        ros-humble-cv-bridge ros-humble-image-transport python3-opencv \
        python3-colcon-common-extensions python3-rosdep python3-pytest git \
    && if [ "$WITH_NAV" = 1 ]; then apt-get install -y --no-install-recommends \
        ros-humble-navigation2 ros-humble-nav2-bringup ros-humble-slam-toolbox ros-humble-robot-localization; fi \
    && rm -rf /var/lib/apt/lists/*

RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && mkdir -p /opt/robotics/manifest /workspace && chown ${UID}:${GID} /workspace \
    && echo 'source /opt/ros/humble/setup.bash' >> /etc/bash.bashrc \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt

COPY scripts/env-check.sh /usr/local/bin/env-check
COPY environments/humble/ros-base/colcon-defaults.yaml /opt/robotics/colcon-defaults.yaml
RUN chmod 0755 /usr/local/bin/env-check && chmod 0644 /opt/robotics/colcon-defaults.yaml

LABEL org.opencontainers.image.title="robotics-ros-humble-base" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments"
USER ${USERNAME}
WORKDIR /workspace
CMD ["bash"]

# robotics-ros-jazzy-base: ROS 2 Jazzy + MoveIt 2 + ros2_control + UR description, non-root user.
ARG ROS_BASE_IMAGE=ros:jazzy-ros-base
FROM ${ROS_BASE_IMAGE}

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
ARG WITH_NAV=0
ENV DEBIAN_FRONTEND=noninteractive ROS_DOMAIN_ID=42 ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST

RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-jazzy-moveit ros-jazzy-ros2-control ros-jazzy-ros2-controllers \
        ros-jazzy-xacro ros-jazzy-robot-state-publisher ros-jazzy-joint-state-publisher \
        ros-jazzy-tf2-tools ros-jazzy-rviz2 ros-jazzy-ur-description ros-jazzy-ur-moveit-config \
        ros-jazzy-cv-bridge ros-jazzy-image-transport python3-opencv \
        python3-colcon-common-extensions python3-rosdep git \
    && if [ "$WITH_NAV" = 1 ]; then apt-get install -y --no-install-recommends \
        ros-jazzy-navigation2 ros-jazzy-nav2-bringup ros-jazzy-slam-toolbox ros-jazzy-robot-localization; fi \
    && rm -rf /var/lib/apt/lists/*

# ros:jazzy images ship a default 'ubuntu' user with UID 1000; reuse the UID for our user.
RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && mkdir -p /opt/robotics/manifest /workspace && chown ${UID}:${GID} /workspace \
    && echo 'source /opt/ros/jazzy/setup.bash' >> /etc/bash.bashrc \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt

COPY scripts/env-check.sh /usr/local/bin/env-check
RUN chmod 0755 /usr/local/bin/env-check

LABEL org.opencontainers.image.title="robotics-ros-jazzy-base" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments"
USER ${USERNAME}
WORKDIR /workspace
CMD ["bash"]

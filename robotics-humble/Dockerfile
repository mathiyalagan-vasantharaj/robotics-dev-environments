# robotics-humble: the main ROS 2 robotics development environment (one of the two main environments; the
# other is px4-sitl). Ubuntu 22.04 + ROS 2 Humble desktop (RViz2, rqt), MoveIt 2, ros2_control, Universal Robots,
# Gazebo Fortress (ros_gz: the Gazebo release paired with Humble, used by ur_simulation_gz) and Gazebo Classic 11
# (gazebo_ros_pkgs: used by the Humble TurtleBot3 simulations), Nav2, SLAM Toolbox, Cartographer,
# robot_localization, TurtleBot3, colcon/rosdep/vcstool, C++/Python tools, plus MuJoCo and PyBullet in the system
# Python 3.10 (so ROS 2 nodes can import them) and an optional PyTorch/RL layer (TORCH_VARIANT).
# Gazebo Harmonic is deliberately NOT here: it lives in px4-sitl (see docs/compatibility-matrix.md).
ARG ROS_BASE_IMAGE=ros:humble
FROM ${ROS_BASE_IMAGE}

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC LANG=C.UTF-8 \
    ROS_DOMAIN_ID=43 ROS_LOCALHOST_ONLY=1 RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
    TURTLEBOT3_MODEL=burger \
    COLCON_DEFAULTS_FILE=/opt/robotics/colcon-defaults.yaml COLCON_LOG_PATH=log-humble \
    NVIDIA_VISIBLE_DEVICES=all NVIDIA_DRIVER_CAPABILITIES=all

# ROS 2 core development: desktop, manipulation, control, perception helpers, tooling.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-desktop ros-humble-moveit ros-humble-ros2-control ros-humble-ros2-controllers \
        ros-humble-xacro ros-humble-joint-state-publisher-gui ros-humble-tf2-tools \
        ros-humble-ur-description ros-humble-ur-moveit-config ros-humble-ur-robot-driver \
        ros-humble-cv-bridge ros-humble-image-transport ros-humble-vision-opencv \
        ros-humble-rosbag2-storage-mcap ros-humble-joy ros-humble-teleop-twist-joy ros-humble-teleop-twist-keyboard \
        python3-colcon-common-extensions python3-colcon-mixin python3-rosdep python3-vcstool \
        python3-pip python3-pytest python3-opencv python3-scipy \
        build-essential cmake ccache gdb clang-format git less nano sudo \
        iputils-ping iproute2 usbutils socat curl wget \
    && rm -rf /var/lib/apt/lists/*

# Simulation, mobile robots and navigation.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-ros-gz ros-humble-ign-ros2-control ros-humble-ur-simulation-gz \
        ros-humble-gazebo-ros-pkgs ros-humble-gazebo-ros2-control \
        ros-humble-navigation2 ros-humble-nav2-bringup ros-humble-slam-toolbox \
        ros-humble-cartographer ros-humble-cartographer-ros ros-humble-robot-localization \
        ros-humble-turtlebot3 ros-humble-turtlebot3-simulations ros-humble-turtlebot3-msgs \
        ros-humble-dynamixel-sdk \
    && rm -rf /var/lib/apt/lists/* \
    && pip3 install --no-cache-dir pybullet==3.2.7 "typing_extensions>=4.8"

# Research simulators and RL tooling in the system Python 3.10, guarded by constraints.txt (keeps the apt numpy
# 1.21 and setuptools < 80 that ROS 2 Humble and colcon need). TORCH_VARIANT: cu126 (CUDA 12.6 wheels, default; the
# wheels carry the CUDA runtime, the host needs only the NVIDIA driver >= 560), cpu (smaller) or none (no ML layer).
ARG TORCH_VARIANT=cu126
COPY robotics-humble/constraints.txt robotics-humble/requirements-sim.txt robotics-humble/requirements-ml.txt /opt/robotics/pip/
RUN pip3 install --no-cache-dir -c /opt/robotics/pip/constraints.txt -r /opt/robotics/pip/requirements-sim.txt
RUN if [ "${TORCH_VARIANT}" != none ]; then \
        pip3 install --no-cache-dir -c /opt/robotics/pip/constraints.txt \
            --index-url "https://download.pytorch.org/whl/${TORCH_VARIANT}" --extra-index-url https://pypi.org/simple \
            "torch>=2.6,<3" "torchvision>=0.21,<1" \
        && pip3 install --no-cache-dir -c /opt/robotics/pip/constraints.txt -r /opt/robotics/pip/requirements-ml.txt; \
    fi \
    && python3 -c "import numpy, setuptools; assert numpy.__version__ == '1.21.5', numpy.__version__; assert int(setuptools.__version__.split('.')[0]) < 80" \
    && pip3 freeze > /tmp/pip-freeze.txt
# Gazebo transport stays on this machine and in its own partition, so Fortress here and Harmonic in px4-sitl
# (both on the host network) never see each other's topics. MuJoCo renders offscreen with EGL by default.
ENV IGN_IP=127.0.0.1 IGN_PARTITION=robotics-humble GZ_IP=127.0.0.1 GZ_PARTITION=robotics-humble \
    MUJOCO_GL=egl PIP_CONSTRAINT=/opt/robotics/pip/constraints.txt

# Non-root user with the host UID/GID (bind-mounted files stay yours) and passwordless sudo inside the
# container, so extra packages can be tried with apt before they are added here.
RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} && chmod 0440 /etc/sudoers.d/${USERNAME} \
    && install -d -o ${UID} -g ${GID} /workspace /home/${USERNAME}/.ignition /home/${USERNAME}/.gazebo /home/${USERNAME}/.ros \
    && mkdir -p /opt/robotics/manifest \
    && printf '%s\n' 'source /opt/ros/humble/setup.bash' \
        '[ -f /usr/share/gazebo/setup.sh ] && . /usr/share/gazebo/setup.sh' \
        '[ -f /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash ] && . /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash' \
        >> /etc/bash.bashrc \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt && mv /tmp/pip-freeze.txt /opt/robotics/manifest/pip-freeze.txt

COPY scripts/env-check.sh /usr/local/bin/env-check
COPY robotics-humble/colcon-defaults.yaml /opt/robotics/colcon-defaults.yaml
RUN chmod 0755 /usr/local/bin/env-check && chmod 0644 /opt/robotics/colcon-defaults.yaml

LABEL org.opencontainers.image.title="robotics-humble" \
      org.opencontainers.image.description="ROS 2 Humble, MoveIt 2, UR, Gazebo Fortress + Classic, Nav2, SLAM, TurtleBot3, MuJoCo, PyBullet, PyTorch" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments" \
      org.opencontainers.image.licenses="MIT"
USER ${USERNAME}
RUN rosdep update --rosdistro humble >/dev/null
WORKDIR /workspace
CMD ["bash"]

# px4-sitl: PX4 drone simulation environment (one of the two main environments; the other is robotics-humble).
# Ubuntu 22.04 + ROS 2 Humble (ros-base) + Gazebo Harmonic (the Gazebo release PX4 v1.15+ uses for gz_* targets on
# Ubuntu 22.04) + ros_gz bridge built for Harmonic + PX4 build toolchain + Micro XRCE-DDS Agent v2.4.2 + MAVLink tools.
#
# Why a separate environment: robotics-humble uses Gazebo Fortress (ros-humble-ros-gz*). The Harmonic bridge
# package ros-humble-ros-gzharmonic-bridge declares "Conflicts: ros-humble-ros-gz-bridge", so the two Gazebo stacks
# cannot share one image. This image starts from plain ros:humble, so it contains no Fortress packages.
#
# The PX4 source tree is NOT in the image: robotics-env mounts the host checkout at /px4 and puts the container's
# build output in the named volume robotics-px4-build, so host builds and container builds never overwrite each other.
ARG ROS_BASE_IMAGE=ros:humble
FROM ${ROS_BASE_IMAGE}

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
# PX4 v1.18 docs (middleware/uxrce_dds.md): ROS 2 Humble = Fast DDS 2.6.x = Agent v2.4.2, UXRCE_DDS_CLIENT_USE_DDS_V3 unset.
ARG XRCE_AGENT_VERSION=v2.4.2
ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC LANG=C.UTF-8

# Gazebo Harmonic from packages.osrfoundation.org (not in Ubuntu 22.04), the Harmonic build of the ROS 2 bridge,
# and the PX4 simulation toolchain (from PX4 Tools/setup/ubuntu.sh).
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates gnupg \
    && curl -fsSL https://packages.osrfoundation.org/gazebo.gpg -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable jammy main" \
        > /etc/apt/sources.list.d/gazebo-stable.list \
    && apt-get update && apt-get install -y --no-install-recommends \
        gz-harmonic ros-humble-ros-gzharmonic-bridge \
        build-essential cmake ninja-build ccache gdb git less nano sudo rsync unzip zip file bc \
        astyle cppcheck lcov shellcheck libxml2-dev libxml2-utils libeigen3-dev libopencv-dev libunwind-dev \
        libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-bad gstreamer1.0-plugins-base \
        gstreamer1.0-plugins-good gstreamer1.0-plugins-ugly gstreamer1.0-libav \
        python3-dev python3-pip python3-setuptools python3-wheel python3-venv \
        python3-colcon-common-extensions python3-rosdep python3-vcstool \
        iputils-ping iproute2 usbutils socat wget \
    && rm -rf /var/lib/apt/lists/*

# PX4 build/SITL Python dependencies, guarded by px4-sitl/constraints.txt (numpy < 2 for ROS 2 Humble's compiled
# message modules; setuptools < 80 for colcon).
COPY px4-sitl/constraints.txt /opt/robotics/pip/constraints.txt
COPY px4-sitl/requirements.txt /opt/robotics/pip/requirements-px4.txt
RUN pip3 install --no-cache-dir -c /opt/robotics/pip/constraints.txt -r /opt/robotics/pip/requirements-px4.txt mavproxy \
    && python3 -c "import numpy, setuptools; assert numpy.__version__ < '2', numpy.__version__; assert int(setuptools.__version__.split('.')[0]) < 80"

# Micro XRCE-DDS Agent (PX4 <-> ROS 2 bridge), installed to /usr/local and linked against ROS 2 Humble's own Fast DDS
# 2.6 / Fast CDR 1.0 (exactly PX4's Humble row). The agent's default superbuild fetches Fast DDS branch 2.12.x, which
# no longer exists upstream, so it cannot be built that way any more.
RUN git clone --depth 1 --branch ${XRCE_AGENT_VERSION} https://github.com/eProsima/Micro-XRCE-DDS-Agent.git /tmp/xrce \
    && cmake -S /tmp/xrce -B /tmp/xrce/build -DCMAKE_BUILD_TYPE=Release \
        -DUAGENT_USE_SYSTEM_FASTDDS=ON -DUAGENT_USE_SYSTEM_FASTCDR=ON -DCMAKE_PREFIX_PATH=/opt/ros/humble \
        -DCMAKE_INSTALL_RPATH="/usr/local/lib;/opt/ros/humble/lib" \
    && cmake --build /tmp/xrce/build -j"$(nproc)" && cmake --install /tmp/xrce/build && ldconfig \
    && rm -rf /tmp/xrce

# Non-root user with the host UID/GID (bind-mounted files stay yours), passwordless sudo inside the container.
RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} && chmod 0440 /etc/sudoers.d/${USERNAME} \
    && install -d -o ${UID} -g ${GID} /workspace /px4 /px4/build /home/${USERNAME}/.gz /home/${USERNAME}/.ccache /home/${USERNAME}/.ros \
    && mkdir -p /opt/robotics/manifest \
    && printf '%s\n' 'source /opt/ros/humble/setup.bash' >> /etc/bash.bashrc \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt && pip3 freeze > /opt/robotics/manifest/pip-freeze.txt

COPY scripts/env-check.sh /usr/local/bin/env-check
COPY robotics-humble/colcon-defaults.yaml /opt/robotics/colcon-defaults.yaml
RUN chmod 0755 /usr/local/bin/env-check && chmod 0644 /opt/robotics/colcon-defaults.yaml

# ROS 2: same domain and localhost-only discovery as robotics-humble and native Isaac Sim.
# Gazebo transport: loopback only and its own partition (robotics-humble's Fortress uses another one).
# PX4_PARAM_UXRCE_DDS_PTCFG=1: PX4 asks the XRCE agent for a localhost-only participant. Needed because the agent uses
# Fast DDS directly and ignores ROS_LOCALHOST_ONLY: without it the agent announces itself on the LAN and localhost-only
# ROS 2 nodes never discover the /fmu topics. (PX4 v1.18 applies PX4_PARAM_<name> variables at SITL startup.)
# If you switch ROS_LOCALHOST_ONLY to 0, also pass PX4_PARAM_UXRCE_DDS_PTCFG=0.
# PX4: source mount /px4; GIT_SUBMODULES_ARE_EVIL stops the build from running "git submodule update" in the mounted
# host checkout; ccache speeds up rebuilds.
ENV ROS_DOMAIN_ID=43 ROS_LOCALHOST_ONLY=1 RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
    COLCON_DEFAULTS_FILE=/opt/robotics/colcon-defaults.yaml COLCON_LOG_PATH=log-humble \
    GZ_IP=127.0.0.1 GZ_PARTITION=px4-sitl PX4_PARAM_UXRCE_DDS_PTCFG=1 \
    PX4_DIR=/px4 GIT_SUBMODULES_ARE_EVIL=1 CCACHE_DIR=/home/${USERNAME}/.ccache \
    PIP_CONSTRAINT=/opt/robotics/pip/constraints.txt \
    NVIDIA_VISIBLE_DEVICES=all NVIDIA_DRIVER_CAPABILITIES=all
LABEL org.opencontainers.image.title="px4-sitl" \
      org.opencontainers.image.description="PX4 SITL toolchain, Gazebo Harmonic, ros_gz (Harmonic), Micro XRCE-DDS Agent v2.4.2, ROS 2 Humble" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments" \
      org.opencontainers.image.licenses="MIT"
USER ${USERNAME}
WORKDIR /px4
CMD ["bash"]

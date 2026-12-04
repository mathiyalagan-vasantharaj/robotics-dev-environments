# robotics-gazebo-harmonic: Gazebo Harmonic (gz-sim 8) physics with its Python API on Ubuntu 22.04,
# no ROS. Used by the UR5 benchmark's Gazebo adapter (Gazebo Fortress has no Python API).
# Headless: only the simulation library, CLI and Python bindings, no GUI.
FROM ubuntu:22.04
ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
ENV DEBIAN_FRONTEND=noninteractive GZ_IP=127.0.0.1 PYTHONDONTWRITEBYTECODE=1
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
    && curl -fsSL https://packages.osrfoundation.org/gazebo.gpg -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable jammy main" \
       > /etc/apt/sources.list.d/gazebo-stable.list \
    && apt-get update && apt-get install -y --no-install-recommends \
        python3-gz-sim8 gz-sim8-cli libgz-sim8-plugins libgz-physics7-dartsim gz-tools2 libsdformat14 \
        python3-numpy python3-yaml python3-pytest \
    && rm -rf /var/lib/apt/lists/* \
    # gz-sim loads the physics engine by its unversioned name, which only the -dev package provides.
    && d=/usr/lib/x86_64-linux-gnu/gz-physics-7/engine-plugins \
    && ln -s libgz-physics7-dartsim-plugin.so.7 $d/libgz-physics-dartsim-plugin.so \
    && ln -s libgz-physics7-dartsim-plugin.so.7 $d/libgz-physics7-dartsim-plugin.so
RUN groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && mkdir -p /opt/robotics/manifest /workspace && chown ${UID}:${GID} /workspace \
    && dpkg-query -W > /opt/robotics/manifest/dpkg.txt
COPY scripts/env-check.sh /usr/local/bin/env-check
RUN chmod 0755 /usr/local/bin/env-check
LABEL org.opencontainers.image.title="robotics-gazebo-harmonic" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments"
USER ${USERNAME}
WORKDIR /workspace
CMD ["bash"]

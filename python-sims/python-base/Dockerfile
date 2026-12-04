# robotics-python-base: scientific Python + OpenGL/EGL/OSMesa runtime, no ROS.
# Parent of robotics-mujoco and robotics-pybullet.
FROM python:3.11-slim-bookworm

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000

ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        libgl1 libegl1 libgles2 libglfw3 libosmesa6 libglew2.2 \
        ffmpeg ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*

COPY python-sims/python-base/requirements.txt /tmp/requirements-base.txt
RUN pip install -r /tmp/requirements-base.txt && rm /tmp/requirements-base.txt

# Non-root user matching the host UID/GID, so bind-mounted files stay owned by you.
RUN groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && mkdir -p /opt/robotics/manifest /workspace && chown ${UID}:${GID} /workspace

COPY scripts/env-check.sh /usr/local/bin/env-check
RUN chmod 0755 /usr/local/bin/env-check
RUN pip freeze > /opt/robotics/manifest/pip-freeze-base.txt

LABEL org.opencontainers.image.title="robotics-python-base" \
      org.opencontainers.image.source="https://github.com/mathiyalagan-vasantharaj/robotics-dev-environments" \
      org.opencontainers.image.licenses="MIT"

USER ${USERNAME}
WORKDIR /workspace
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["bash"]

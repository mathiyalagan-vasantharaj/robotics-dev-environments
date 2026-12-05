# robotics-ur5-bench (extra, project-specific): the UR5 multi-simulator benchmark runner.
# Python 3.11 + the exact package set in requirements.lock (MuJoCo 3.17.0, PyBullet 3.2.7, numpy 2.x, pytest), the
# versions the published benchmark results were produced with. Kept separate from robotics-humble on purpose: the
# benchmark pins numpy 2.x and Python 3.11 for reproducibility, while ROS 2 Humble needs numpy 1.21 / Python 3.10.
# Not a development environment; daily MuJoCo/PyBullet work happens in robotics-humble.
FROM python:3.11-slim-bookworm
ARG USERNAME=dev
ARG UID=1000
ARG GID=1000
ENV DEBIAN_FRONTEND=noninteractive PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 MUJOCO_GL=osmesa PYOPENGL_PLATFORM=osmesa
RUN apt-get update && apt-get install -y --no-install-recommends \
        libgl1 libegl1 libgles2 libglfw3 libosmesa6 libglew2.2 ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*
COPY extras/ur5-bench/requirements.lock /tmp/requirements.lock
RUN pip install --no-deps -r /tmp/requirements.lock && pip check && rm /tmp/requirements.lock \
    && groupadd --gid ${GID} ${USERNAME} \
    && useradd --uid ${UID} --gid ${GID} --create-home --shell /bin/bash ${USERNAME} \
    && mkdir -p /opt/robotics/manifest /workspace && chown ${UID}:${GID} /workspace \
    && pip freeze > /opt/robotics/manifest/pip-freeze.txt
COPY scripts/env-check.sh /usr/local/bin/env-check
RUN chmod 0755 /usr/local/bin/env-check
LABEL org.opencontainers.image.title="robotics-ur5-bench" \
      org.opencontainers.image.description="UR5 benchmark runner: Python 3.11, MuJoCo 3.17.0, PyBullet 3.2.7, pytest (pinned lock)"
USER ${USERNAME}
WORKDIR /workspace

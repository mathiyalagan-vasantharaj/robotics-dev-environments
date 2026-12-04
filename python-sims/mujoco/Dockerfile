# robotics-mujoco: MuJoCo (pinned) on robotics-python-base.
ARG BASE_IMAGE=robotics-python-base:latest
FROM ${BASE_IMAGE}
ARG MUJOCO_VERSION=3.17.0
USER root
RUN pip install "mujoco==${MUJOCO_VERSION}" \
    && pip freeze > /opt/robotics/manifest/pip-freeze.txt
LABEL org.opencontainers.image.title="robotics-mujoco" \
      org.opencontainers.image.version="${MUJOCO_VERSION}"
# Headless by default; use MUJOCO_GL=glfw for the interactive viewer with X11.
ENV MUJOCO_GL=osmesa PYOPENGL_PLATFORM=osmesa
USER dev

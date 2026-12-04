# robotics-pybullet: PyBullet (pinned) on robotics-python-base.
ARG BASE_IMAGE=robotics-python-base:latest
FROM ${BASE_IMAGE}
ARG PYBULLET_VERSION=3.2.7
USER root
RUN pip install "pybullet==${PYBULLET_VERSION}" \
    && pip freeze > /opt/robotics/manifest/pip-freeze.txt
LABEL org.opencontainers.image.title="robotics-pybullet" \
      org.opencontainers.image.version="${PYBULLET_VERSION}"
USER dev

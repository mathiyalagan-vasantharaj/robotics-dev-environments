# robotics-ur5-bench: MuJoCo + PyBullet + pytest in one environment, for the UR5 benchmark runner
# and cross-simulator tests (same Python, same numpy for both simulators).
ARG BASE_IMAGE=robotics-mujoco:latest
FROM ${BASE_IMAGE}
ARG PYBULLET_VERSION=3.2.7
USER root
COPY python-sims/ur5-bench/requirements.txt /tmp/requirements-bench.txt
RUN pip install "pybullet==${PYBULLET_VERSION}" -r /tmp/requirements-bench.txt && rm /tmp/requirements-bench.txt \
    && pip freeze > /opt/robotics/manifest/pip-freeze.txt
LABEL org.opencontainers.image.title="robotics-ur5-bench"
USER dev

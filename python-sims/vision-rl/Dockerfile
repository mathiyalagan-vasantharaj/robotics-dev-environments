# robotics-vision-rl: computer vision + reinforcement learning on CPU (OPTIONAL, build on demand).
# OpenCV (headless), PyTorch CPU wheels, Gymnasium with MuJoCo environments, Stable-Baselines3.
# GPU training: use a host virtual environment with the NVIDIA driver, or this image with the NVIDIA Container
# Toolkit and the CUDA PyTorch wheels (not configured on the reference machine).
ARG BASE_IMAGE=robotics-mujoco:latest
FROM ${BASE_IMAGE}
USER root
RUN pip install --index-url https://download.pytorch.org/whl/cpu "torch>=2.4,<3" \
    && pip install "opencv-python-headless>=4.10,<5" "gymnasium[mujoco]>=1.0,<2" "stable-baselines3>=2.3,<3" \
        "matplotlib>=3.8,<4" "pandas>=2.2,<3" \
    && pip freeze > /opt/robotics/manifest/pip-freeze.txt
LABEL org.opencontainers.image.title="robotics-vision-rl"
USER dev

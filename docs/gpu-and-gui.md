# GPU and GUI

## GUI (X11)
1. Once per login session: `scripts/x11-allow.sh` (grants X11 access to your own user only: `xhost +SI:localuser:$USER`).
2. Start any environment; the launcher and Compose pass `DISPLAY`, the X11 socket and `/dev/dri`.
3. RViz2, Gazebo, rqt, the MuJoCo viewer (`MUJOCO_GL=glfw python -m mujoco.viewer`) and PyBullet GUI open on your desktop.

Without the NVIDIA Container Toolkit, OpenGL in containers uses Mesa on the integrated GPU (`/dev/dri`) or software
rendering. That is enough for RViz2 and small Gazebo worlds. For heavy rendering, use the toolkit (below).
Wayland desktops work through XWayland (the default on Ubuntu).

## NVIDIA GPU

### Option A: NVIDIA Container Toolkit (recommended, full GPU: CUDA + OpenGL/Vulkan)
```bash
# NVIDIA's apt repository: https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
docker info | grep -i nvidia            # shows the nvidia runtime
robotics-env --gpu robotics-humble           # Gazebo/RViz rendered on the NVIDIA GPU
robotics-env --gpu robotics-humble python3 -c "import torch; print(torch.cuda.get_device_name(0))"
```
`--gpu` then adds `--gpus all`, `NVIDIA_DRIVER_CAPABILITIES=all` and the PRIME offload variables
(`__NV_PRIME_RENDER_OFFLOAD=1`, `__GLX_VENDOR_LIBRARY_NAME=nvidia`) for hybrid laptops. Compose:
`docker compose -f docker-compose.yml -f docker-compose.gpu.yml up -d robotics-humble`.

### Option B: without the toolkit (CUDA/compute only)
If the toolkit is not installed, `robotics-env --gpu <env>` passes the driver's device nodes (`/dev/nvidia*`) and its
compute libraries (`libcuda`, `libnvidia-ml`, `libnvidia-ptxjitcompiler`, `libnvidia-nvvm`, `nvidia-smi`) into the
container read-only. PyTorch CUDA training, `nvidia-smi` and cuDNN work; OpenGL does not. The launcher prints a note when
it uses this mode. Compose has no equivalent; it needs the toolkit.

### CUDA versions
`robotics-humble` installs PyTorch wheels built for **CUDA 12.6** (`TORCH_VARIANT=cu126`, default); the wheels carry the CUDA
runtime, cuDNN and cuBLAS, so no CUDA toolkit is installed on the host or in the image. Requirement: NVIDIA driver >= 560.
Driver 580 supports CUDA up to 13.0. Smaller image: `TORCH_VARIANT=cpu scripts/build.sh robotics-humble` (CPU wheels) or
`TORCH_VARIANT=none` (no ML layer). Verified on the reference machine without the toolkit (option B):
`torch.cuda.is_available()` is True, a 4096x4096 matmul runs on the RTX 4050.

## Headless
CI and batch runs: MuJoCo `MUJOCO_GL=egl` (default in robotics-humble; offscreen rendering verified); PyBullet `p.DIRECT`;
Gazebo server only (`ign gazebo -s`, `gz sim -s`, `gzserver`); PX4 `HEADLESS=1`.

## Troubleshooting
| Symptom | Fix |
|---|---|
| `cannot open display` / `Authorization required` | run `scripts/x11-allow.sh`; check `echo $DISPLAY` on the host |
| Gazebo/RViz black window or very slow | `robotics-env --gpu …` with the toolkit, or try `LIBGL_ALWAYS_SOFTWARE=1` to confirm it is a GL issue |
| `groups: cannot find name for group ID …` | harmless: the host's `render`/`video` group IDs have no name inside the image |
| `torch.cuda.is_available()` is False | start with `--gpu`; check `nvidia-smi` inside the container |

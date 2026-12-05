#!/usr/bin/env bash
# Smoke tests for the python-sims images. Throw-away containers (--rm), no network, no host mounts.
set -euo pipefail
run() { docker run --rm --network none --name "$1" "$2" bash -c "$3"; }

echo "== robotics-mujoco"
run robotics-mujoco-test robotics-mujoco:latest '
env-check
python3 - <<PY
import mujoco, numpy as np
xml = """<mujoco><worldbody><light pos="0 0 3"/><geom type="plane" size="1 1 .1"/>
<body pos="0 0 1"><freejoint/><geom type="box" size=".1 .1 .1" mass="1"/></body></worldbody></mujoco>"""
m = mujoco.MjModel.from_xml_string(xml); d = mujoco.MjData(m)
for _ in range(2000): mujoco.mj_step(m, d)
z = d.qpos[2]; assert 0.05 < z < 0.2, z
r = mujoco.Renderer(m, 64, 64); r.update_scene(d); img = r.render()
assert img.shape == (64, 64, 3) and img.std() > 0
print(f"PASS mujoco {mujoco.__version__}: box settled at z={z:.3f} after {d.time:.2f}s sim; offscreen render {img.shape}")
PY'

echo "== robotics-pybullet"
run robotics-pybullet-test robotics-pybullet:latest '
python3 - <<PY
import pybullet as p, pybullet_data
p.connect(p.DIRECT); p.setAdditionalSearchPath(pybullet_data.getDataPath()); p.setGravity(0, 0, -9.81)
p.loadURDF("plane.urdf"); robot = p.loadURDF("kuka_iiwa/model.urdf", useFixedBase=True)
n = p.getNumJoints(robot)
for j in range(n): p.setJointMotorControl2(robot, j, p.POSITION_CONTROL, targetPosition=0.3)
for _ in range(1000): p.stepSimulation()
err = max(abs(p.getJointState(robot, j)[0] - 0.3) for j in range(n))
assert n == 7 and err < 0.02, (n, err)
w, h, rgb, *_ = p.getCameraImage(64, 64)
print(f"PASS pybullet {p.getAPIVersion()}: {n}-joint arm tracked targets (max err {err:.4f} rad); camera {w}x{h}")
PY'

echo "== robotics-gazebo-harmonic"
run robotics-gazebo-harmonic-test robotics-gazebo-harmonic:latest '
cat > /tmp/w.sdf <<SDF
<?xml version="1.0"?><sdf version="1.9"><world name="w">
<plugin filename="gz-sim-physics-system" name="gz::sim::systems::Physics"/>
<model name="ground"><static>true</static><link name="l"><collision name="c"><geometry><plane><normal>0 0 1</normal></plane></geometry></collision></link></model>
<model name="box"><pose>0 0 1 0 0 0</pose><link name="l"><inertial><mass>1</mass></inertial>
<collision name="c"><geometry><box><size>0.2 0.2 0.2</size></box></geometry></collision></link></model>
</world></sdf>
SDF
python3 - <<PY
import gz.math7  # noqa: F401  (registers Pose3d for world_pose)
from gz.sim8 import TestFixture, World, Model, Link, world_entity
z = []
def post(info, ecm):
    m = Model(World(world_entity(ecm)).model_by_name(ecm, "box"))
    z.append(Link(m.canonical_link(ecm)).world_pose(ecm).pos().z())
f = TestFixture("/tmp/w.sdf"); f.on_post_update(post); f.finalize(); f.server().run(True, 2000, False)
assert len(z) == 2000 and 0.05 < z[-1] < 0.2, (len(z), z[-1])
print(f"PASS gazebo harmonic (gz-sim 8, DART): box settled at z={z[-1]:.3f} after 2000 steps")
PY'
if docker image inspect robotics-vision-rl:latest >/dev/null 2>&1; then
docker run --rm --network none robotics-vision-rl:latest python3 -c '
import cv2, torch, gymnasium as gym, stable_baselines3 as sb3
m = sb3.PPO("MlpPolicy", gym.make("CartPole-v1"), n_steps=64, batch_size=32, verbose=0); m.learn(128)
print(f"PASS vision-rl: opencv {cv2.__version__}, torch {torch.__version__}, gymnasium {gym.__version__}, sb3 {sb3.__version__} (PPO smoke run)")'
fi
echo "ALL SMOKE TESTS PASSED"

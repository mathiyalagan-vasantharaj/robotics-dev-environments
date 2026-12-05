"""Isaac Sim 5.1 -> ROS 2 Humble check: headless Isaac Sim publishes /clock through its ROS 2 bridge.

Run with Isaac Sim's own Python (native install), using the bridge's bundled Humble libraries:
    tests/smoke-test-isaac-ros2.sh        (sets the environment, runs this, and checks /clock from robotics-humble)
Isaac Sim is not modified; it only runs for SECONDS of wall time. Nothing else heavy should use the GPU meanwhile.
"""
import os
import sys
import time

SECONDS = float(os.environ.get("ISAAC_TEST_SECONDS", "60"))

from isaacsim import SimulationApp  # noqa: E402  (must come first in Isaac Sim scripts)

app = SimulationApp({"headless": True, "renderer": "RayTracedLighting", "width": 320, "height": 240})

import omni.graph.core as og  # noqa: E402
import omni.kit.app  # noqa: E402
from isaacsim.core.api import World  # noqa: E402
from isaacsim.core.utils.extensions import enable_extension  # noqa: E402

enable_extension("isaacsim.ros2.bridge")
app.update()
print(f"[isaac-ros2-test] ROS_DISTRO={os.environ.get('ROS_DISTRO')} ROS_DOMAIN_ID={os.environ.get('ROS_DOMAIN_ID')} "
      f"ROS_LOCALHOST_ONLY={os.environ.get('ROS_LOCALHOST_ONLY')} RMW={os.environ.get('RMW_IMPLEMENTATION')}", flush=True)

world = World(stage_units_in_meters=1.0)
og.Controller.edit(
    {"graph_path": "/ROS2Clock", "evaluator_name": "execution"},
    {
        og.Controller.Keys.CREATE_NODES: [
            ("tick", "omni.graph.action.OnPlaybackTick"),
            ("simtime", "isaacsim.core.nodes.IsaacReadSimulationTime"),
            ("clock", "isaacsim.ros2.bridge.ROS2PublishClock"),
        ],
        og.Controller.Keys.CONNECT: [
            ("tick.outputs:tick", "clock.inputs:execIn"),
            ("simtime.outputs:simulationTime", "clock.inputs:timeStamp"),
        ],
    },
)
world.reset()
world.play()
print("[isaac-ros2-test] publishing /clock", flush=True)
t0 = time.time()
steps = 0
while time.time() - t0 < SECONDS and app.is_running():
    world.step(render=True)  # an app update: OmniGraph (OnPlaybackTick -> ROS2PublishClock) only runs on updates
    steps += 1
print(f"[isaac-ros2-test] done: {steps} physics steps in {time.time() - t0:.0f} s", flush=True)
app.close()
sys.exit(0)

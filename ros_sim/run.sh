#!/bin/bash

CONTAINER_NAME=ros_sim_container
IMAGE_NAME=ros_sim_humble

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
HOST_WS=${PROJECT_ROOT}/ros_sim_ws

mkdir -p $HOST_WS

if [ "$(docker ps -aq -f name=^${CONTAINER_NAME}$)" ]; then
    docker rm -f ${CONTAINER_NAME}
fi

xhost +local:docker

docker run -it \
    --name ${CONTAINER_NAME} \
    --net=host \
    --ipc=host \
    --privileged \
    -e DISPLAY=$DISPLAY \
    -e QT_X11_NO_MITSHM=1 \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v ${HOST_WS}:/root/robot_sim_ws \
    ${IMAGE_NAME} \
    bash -c '
        if [ ! -d /root/robot_sim_ws/src ] || [ -z "$(ls -A /root/robot_sim_ws/src 2>/dev/null)" ]; then
            echo "Initializing workspace from image..."
            cp -r /root/robot_sim_ws_image/* /root/robot_sim_ws/ 2>/dev/null || true
        fi

        source /opt/ros/humble/setup.bash
        source /root/robot_sim_ws/install/setup.bash
        exec bash
    '

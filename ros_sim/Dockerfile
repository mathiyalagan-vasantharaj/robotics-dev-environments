FROM ros:humble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    ros-humble-desktop \
    ros-dev-tools \
    python3-colcon-common-extensions \
    python3-pip \
    git \
    nano \
    vim \
    x11-apps \
    ros-humble-gazebo-* \
    ros-humble-moveit \
    ros-humble-ros2-control \
    ros-humble-ros2-controllers \
    ros-humble-gazebo-ros2-control \
    ros-humble-joint-state-publisher \
    ros-humble-joint-state-publisher-gui \
    ros-humble-robot-state-publisher \
    ros-humble-xacro \
    ros-humble-tf2-tools \
    ros-humble-rviz2 \
    python3-opencv \
    && rm -rf /var/lib/apt/lists/*

RUN pip3 install pybullet numpy scipy matplotlib

RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc
RUN echo "source /usr/share/gazebo/setup.sh" >> /root/.bashrc

WORKDIR /root/robot_sim_ws/src

RUN git clone -b humble https://github.com/ros-planning/moveit_resources.git

WORKDIR /root/robot_sim_ws
RUN /bin/bash -c "source /opt/ros/humble/setup.bash && colcon build --symlink-install"

RUN echo "source /root/robot_sim_ws/install/setup.bash" >> /root/.bashrc
RUN cp -r /root/robot_sim_ws /root/robot_sim_ws_image

CMD ["bash"]

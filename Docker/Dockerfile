FROM ros:jazzy

# Create workspace
WORKDIR /ws

# Install deps
RUN apt-get update && apt-get install -y \
    python3-colcon-common-extensions \
    python3-rosdep \
    libbenchmark-dev \
    ros-jazzy-ament-cmake-gtest \
    ros-jazzy-launch-ros \
    build-essential \
    cmake \
 && rm -rf /var/lib/apt/lists/*

# Initialize rosdep (if needed)
RUN rosdep update || true

# Copy *this* package (trochoids_sagar_test) into /ws/src/trochoids
COPY . /ws/src/trochoids

# Source ROS 2 and build
RUN bash -c "source /opt/ros/jazzy/setup.bash && \
    colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON"

# Source the workspace setup
RUN echo "source /opt/ros/jazzy/setup.bash" >> ~/.bashrc && \
    echo "source /ws/install/setup.bash" >> ~/.bashrc

# Default command - source and provide bash
CMD ["/bin/bash", "-c", "source /opt/ros/jazzy/setup.bash && source /ws/install/setup.bash && exec /bin/bash"]

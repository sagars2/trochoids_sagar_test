# Toolchains only: source is mounted at run time, so these rarely need rebuilding.
FROM ros:noetic AS ros1
RUN apt-get update && apt-get install -y --no-install-recommends \
    libbenchmark-dev libgtest-dev python3-catkin-tools ros-noetic-roslaunch \
 && rm -rf /var/lib/apt/lists/*

FROM ros:jazzy AS ros2
RUN apt-get update && apt-get install -y --no-install-recommends \
    cppcheck libbenchmark-dev ninja-build pipx \
    ros-jazzy-ament-cmake-gtest ros-jazzy-ament-lint-auto ros-jazzy-ament-lint-common \
    ros-jazzy-launch-ros \
 && PIPX_BIN_DIR=/usr/local/bin pipx install lizard==1.17.10 \
 && rm -rf /var/lib/apt/lists/*

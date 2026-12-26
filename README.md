![workflow status badge](https://github.com/sagars2/trochoids_sagar_test/actions/workflows/ci-tests.yml/badge.svg)
# Time-Optimal Path Planning in a Constant Wind for Uncrewed Aerial Vehicles using Dubins Set Classification 

This repository contains code for the paper
**<a href="https://arxiv.org/abs/2306.11845">"Time-Optimal Path Planning in a Constant Wind for Uncrewed Aerial Vehicles using Dubins Set Classification"</a>**  by *<a href="https://bradymoon.com">Brady Moon\*</a>, <a href="https://sagars2.com">Sagar Sachdev\*</a>, <a href="https://theairlab.org/team/junbiny/">Junbin Yuan</a>, and <a href="https://www.ri.cmu.edu/ri-faculty/sebastian-scherer/">Sebastian Scherer</a> (\* equal contribution)*.

This codebase includes both a solver for trochoidal paths when there is wind as well as also solving Dubins paths when there is no wind. The Dubins path solutions use the work <a href="http://dx.doi.org/10.1016/S0921-8890(00)00127-5">"Classification of the Dubins set"</a> as well as the correction proposed in the work  <a href="https://www.research-collection.ethz.ch/handle/20.500.11850/615185">"Circling Back: Dubins set Classification Revisited."</a>

<p align="center">   
    <img src="img/Fig1v7-2.png" alt="drawing" style="width:50%;"/>
</p>

## Brief Overview
Time-optimal path planning in high winds for a turning-rate constrained UAV is a challenging problem to solve and is important for deployment and field operations. Previous works have used trochoidal path segments comprising straight and maximum-rate turn segments, as optimal extremal paths in uniform wind conditions. Current methods iterate over all candidate trochoidal trajectory types and select the one that is time-optimal; however, this exhaustive search can be computationally slow. In this paper, we introduce a method to decrease the computation time. This is achieved by reducing the number of candidate trochoidal trajectory types by framing the problem in the air-relative frame and bounding the solution within a subset of candidate trajectories. Our method reduces overall computation by 37.4% compared to pre-existing methods in Bang-Straight-Bang trajectories, freeing up computation for other onboard processes and can lead to significant total computational reductions when solving many trochoidal paths. When used within the framework of a global path planner, faster state expansions help find solutions faster or compute higher-quality paths. We also release our open-source codebase as a C++ package.


## Prerequisites
* A C++17 compiler and CMake 3.16+
* ROS 1 Noetic (Ubuntu 20.04) or ROS 2 Jazzy (Ubuntu 24.04). ROS is optional: without it, the library builds as plain CMake.
* GoogleTest, and optionally Google Benchmark: `sudo apt-get install libgtest-dev libbenchmark-dev`
* Python 3.6+ (For visualizations)

### Building and Installation

The repo contains one workspace per ROS version. Both link to the package files at the root of the repo, so there is only one copy of the code.

```bash
git clone git@github.com:sagars2/trochoids_sagar_test.git
cd trochoids_sagar_test
```

| | ROS 1 | ROS 2 |
|---|---|---|
| Workspace | `cd ros1_ws` | `cd ros2_ws` |
| Build | `catkin build` | `colcon build` |
| Source | `source devel/setup.bash` | `source install/setup.bash` |
| Test | `roslaunch trochoids unit_test.launch` | `colcon test && colcon test-result --verbose` |

To use the library from another package, add `<depend>trochoids</depend>` to its `package.xml` and link it in `CMakeLists.txt`:

```cmake
# ROS 1
find_package(catkin REQUIRED COMPONENTS trochoids)
include_directories(${catkin_INCLUDE_DIRS})
target_link_libraries(my_target ${catkin_LIBRARIES})

# ROS 2 or plain CMake
find_package(trochoids REQUIRED)
target_link_libraries(my_target trochoids::trochoids)
```

### macOS (Apple Silicon)

The library and its tests build natively, without ROS:

```bash
brew install cmake googletest
cmake -S . -B build -DCMAKE_PREFIX_PATH=/opt/homebrew
cmake --build build
ctest --test-dir build
```

`CMAKE_PREFIX_PATH` makes CMake use Homebrew's GoogleTest rather than, for example, one from Conda. To build only the library, add `-DBUILD_TESTING=OFF`. For benchmarks, also install `google-benchmark`.

The ROS workspaces do not build natively on macOS; use Docker.

### Checking both ROS versions in Docker

`tools/dev/check.sh` builds and tests both workspaces in Docker, on Linux or macOS. It also runs the sanitizers, lint and a speed comparison.

### Unit Tests

The test commands above run all the unit tests contained in unit_test_trochoids.cpp and unit_test_trochoid_classification.cpp. Examples of code usage can be found in the unit tests or in the following section.

## Usage

The main function for the trochoid solver is `get_trochoid_path()`. This function takes in the following parameters:

* Start State: [x, y, z, psi]
* Goal State: [x, y, z, psi]
* Wind: [x, y, z]
* Desired Speed (m/s)
* Max Kappa: 1/turning_radius (1/m)
* (Optional) Waypoint Distance: The distance between waypoints in the trochoid path (m)


If there is no wind, it solves for the path using a Dubins path, and if there is wind it uses a trochoidal path. 

### Limits

* With wind, only turn-straight-turn paths are considered, so a turn-turn-turn path could be faster when the goal is within about four turning radii.
* If the wind is as fast as the vehicle or faster, some goals are unreachable and the solver returns `false`. It also returns `false` for a speed or curvature that is not positive, or any value that is not finite.

### Simple Example
```cpp
double wind[3] = {0.3, 0.5, 0};
double desired_speed = 15;
double max_kappa = .02;
double waypoint_distance = 10;

trochoids::XYZPsiState start_state = {0, 0, 110, 0};
trochoids::XYZPsiState goal_state = {500, 0, 110, 0};

std::vector<trochoids::XYZPsiState> trochoid_path;
bool valid = trochoids::get_trochoid_path(start_state, goal_state, trochoid_path, wind, desired_speed, max_kappa, waypoint_distance);
```



## Citation
If you find this work useful, please cite our paper:
```BibTeX
@article{moon2023timeoptimal,
    title={Time-Optimal Path Planning in a Constant Wind for Uncrewed Aerial Vehicles using Dubins Set Classification}, 
    author={Brady Moon and Sagar Sachdev and Junbin Yuan and Sebastian Scherer},
    year={2023},
    journal = {IEEE Robotics and Automation Letters},
    publisher = {IEEE},
    doi = {10.1109/LRA.2023.3333167},
    url = {https://arxiv.org/pdf/2306.11845.pdf},
    video = {https://youtu.be/qOU5gI7JshI}
}
```
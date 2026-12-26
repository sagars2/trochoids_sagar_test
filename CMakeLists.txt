cmake_minimum_required(VERSION 3.16)
project(trochoids VERSION 0.1.0 LANGUAGES CXX)

# Builds with catkin (ROS 1), ament (ROS 2) or, if neither is sourced, plain CMake.
set(ros_version "$ENV{ROS_VERSION}")

include(CTest)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Type of build" FORCE)
endif()

if(ros_version EQUAL 1)
  find_package(catkin REQUIRED)
  catkin_package(INCLUDE_DIRS include LIBRARIES ${PROJECT_NAME})
elseif(ros_version EQUAL 2)
  find_package(ament_cmake REQUIRED)
endif()

add_library(${PROJECT_NAME}
  src/trochoids.cpp
  src/trochoid_utils.cpp
  src/DubinsStateSpace.cpp
)
add_library(${PROJECT_NAME}::${PROJECT_NAME} ALIAS ${PROJECT_NAME})
target_compile_features(${PROJECT_NAME} PUBLIC cxx_std_17)
target_compile_options(${PROJECT_NAME} PRIVATE -Wall -Wextra -Wpedantic)
set_target_properties(${PROJECT_NAME} PROPERTIES POSITION_INDEPENDENT_CODE ON)
# Lets GCC inline across functions despite -fPIC; about 15% faster with wind on GCC 13.
target_compile_options(${PROJECT_NAME} PRIVATE
  $<$<CXX_COMPILER_ID:GNU>:-fno-semantic-interposition>
)
target_include_directories(${PROJECT_NAME} PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:include>
)

#############
## Install ##
#############

install(TARGETS ${PROJECT_NAME} EXPORT ${PROJECT_NAME}Targets
  ARCHIVE DESTINATION lib
  LIBRARY DESTINATION lib
)
# The workspaces link to these directories; without REALPATH the links would be installed.
get_filename_component(include_dir include REALPATH)
get_filename_component(launch_dir launch REALPATH)
install(DIRECTORY ${include_dir}/ DESTINATION include)
install(DIRECTORY ${launch_dir}/ DESTINATION share/${PROJECT_NAME}/launch)

if(ros_version EQUAL 2)
  ament_export_targets(${PROJECT_NAME}Targets)
elseif(NOT ros_version)
  install(EXPORT ${PROJECT_NAME}Targets
    FILE ${PROJECT_NAME}Config.cmake
    NAMESPACE ${PROJECT_NAME}::
    DESTINATION lib/cmake/${PROJECT_NAME}
  )
endif()

#############
## Testing ##
#############

if(BUILD_TESTING)
  find_package(GTest REQUIRED)
  add_executable(${PROJECT_NAME}-test test/unit_test_trochoids.cpp)
  target_link_libraries(${PROJECT_NAME}-test ${PROJECT_NAME} GTest::GTest)
  add_test(NAME ${PROJECT_NAME}-test COMMAND ${PROJECT_NAME}-test)
  install(TARGETS ${PROJECT_NAME}-test RUNTIME DESTINATION lib/${PROJECT_NAME})

  find_package(benchmark QUIET)
  if(benchmark_FOUND)
    add_executable(${PROJECT_NAME}-benchmark test/all_benchmarks.cpp)
    target_link_libraries(${PROJECT_NAME}-benchmark ${PROJECT_NAME} benchmark::benchmark)
    install(TARGETS ${PROJECT_NAME}-benchmark RUNTIME DESTINATION lib/${PROJECT_NAME})
  endif()
endif()

if(ros_version EQUAL 2)
  ament_package()
endif()

# catkin and ament have just installed the workspace's link to package.xml; replace it with the file.
get_filename_component(package_xml package.xml REALPATH)
install(FILES ${package_xml} DESTINATION share/${PROJECT_NAME})

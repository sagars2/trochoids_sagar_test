from launch import LaunchDescription
from launch_ros.actions import Node


def generate_launch_description():
    return LaunchDescription(
        [
            Node(
                package='trochoids',
                executable='trochoids-test',  # was 'type' in ROS1
                name='unit_tests',
                output='screen',
                arguments=[],  # was 'args' in ROS1
            )
        ]
    )

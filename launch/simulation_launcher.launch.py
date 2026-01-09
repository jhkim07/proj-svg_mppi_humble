from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription
from launch.conditions import IfCondition
from launch.substitutions import LaunchConfiguration, PathJoinSubstitution
from launch_ros.actions import Node
from launch_ros.substitutions import FindPackageShare
import os

def generate_launch_description():
    # Declare launch arguments
    workspace_arg = DeclareLaunchArgument(
        'workspace',
        default_value=os.path.join(os.path.expanduser('~'), 'suzlab_ws'),
        description='Workspace path'
    )
    
    map_name_arg = DeclareLaunchArgument(
        'map_name',
        default_value='spielberg',
        description='Map name'
    )
    
    mppi_param_path_arg = DeclareLaunchArgument(
        'mppi_param_path',
        default_value=PathJoinSubstitution([
            FindPackageShare('mppi_controller'),
            'config', 'mppi_controller.yaml'
        ]),
        description='Path to MPPI controller parameter file'
    )
    
    use_rviz_arg = DeclareLaunchArgument(
        'use_rviz',
        default_value='true',
        description='Whether to launch RViz'
    )
    
    use_sim_time_arg = DeclareLaunchArgument(
        'use_sim_time',
        default_value='false',
        description='Whether to use simulation time'
    )
    
    # Racecar model launch
    racecar_model_launch = IncludeLaunchDescription(
        PathJoinSubstitution([
            FindPackageShare('racecar_model'),
            'launch', 'racecar_model.launch.py'
        ])
    )
    
    # RViz node
    rviz_node = Node(
        package='rviz2',
        executable='rviz2',
        name='rviz',
        arguments=['-d', PathJoinSubstitution([
            LaunchConfiguration('workspace'),
            'data', 'rviz', 'rviz.rviz'
        ])],
        condition=IfCondition(LaunchConfiguration('use_rviz'))
    )
    
    # Local costmap generator
    local_costmap_generator_launch = IncludeLaunchDescription(
        PathJoinSubstitution([
            FindPackageShare('local_costmap_generator'),
            'launch', 'local_costmap_generator.launch.py'
        ]),
        launch_arguments={
            'param_path': PathJoinSubstitution([
                FindPackageShare('local_costmap_generator'),
                'config', 'local_costmap_generator_simulation.yaml'
            ])
        }.items()
    )
    
    # Reference waypoint loader
    reference_waypoint_loader_node = Node(
        package='reference_waypoint_loader',
        executable='reference_waypoint_loader_node',
        name='reference_waypoint_loader',
        output='screen',
        parameters=[{
            'reference_waypoint_csv': PathJoinSubstitution([
                LaunchConfiguration('workspace'),
                'data', 'reference_path',
                LaunchConfiguration('map_name'),
                'ego_ref_waypoint.csv'
            ]),
            'reference_waypoint_topic': '/reference_waypoint',
            'reference_path_topic': '/reference_path',
            'reference_rviz_marker_topic': '/rviz_reference_marker',
            'reference_waypoint_v_column_label': 'ref_v',
            'reference_waypoint_frame_id': 'map',
            'reference_waypoint_x_column_label': 'opt_x',
            'reference_waypoint_y_column_label': 'opt_y',
        }]
    )
    
    # Reference SDF generator
    reference_sdf_generator_launch = IncludeLaunchDescription(
        PathJoinSubstitution([
            FindPackageShare('reference_sdf_generator'),
            'launch', 'reference_sdf_generator.launch.py'
        ])
    )
    
    # MPPI controller
    mppi_controller_launch = IncludeLaunchDescription(
        PathJoinSubstitution([
            FindPackageShare('mppi_controller'),
            'launch', 'mppi_controller.launch.py'
        ]),
        launch_arguments={
            'is_simulation': 'true',
            'is_localize_less_mode': 'false',
            'mppi_param_path': LaunchConfiguration('mppi_param_path'),
        }.items()
    )
    
    return LaunchDescription([
        workspace_arg,
        map_name_arg,
        mppi_param_path_arg,
        use_rviz_arg,
        use_sim_time_arg,
        racecar_model_launch,
        rviz_node,
        local_costmap_generator_launch,
        reference_waypoint_loader_node,
        reference_sdf_generator_launch,
        mppi_controller_launch,
    ])

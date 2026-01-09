#!/bin/bash
# RViz2 실행 스크립트

cd /home/jin/ros_ws/proj-svg_mppi_humble
source /opt/ros/humble/setup.bash
source install/setup.bash

# RViz2 실행
echo "RViz2를 실행합니다..."
echo "DISPLAY=$DISPLAY"

# RViz 설정 파일이 있으면 사용
if [ -f "data/rviz/rviz.rviz" ]; then
    rviz2 -d data/rviz/rviz.rviz
else
    rviz2
fi

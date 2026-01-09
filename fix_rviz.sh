#!/bin/bash
# RViz2 오류 수정 스크립트

echo "RViz2 오류 수정 중..."

# 1. 모든 RViz2 프로세스 종료
pkill -9 rviz2
sleep 1

# 2. RViz 설정 파일 확인 및 수정
cd /home/jin/ros_ws/proj-svg_mppi_humble
source /opt/ros/humble/setup.bash
source install/setup.bash

# 설정 파일에서 rviz/를 rviz_default_plugins/로 변경
sed -i 's|Class: rviz/|Class: rviz_default_plugins/|g' src/simulator/launch/gym_bridge.rviz

# 3. 패키지 재빌드
echo "패키지 재빌드 중..."
colcon build --packages-select f1tenth_gym_ros --cmake-args -DCMAKE_BUILD_TYPE=Release

# 4. RViz2 재실행
echo ""
echo "RViz2를 재실행합니다..."
echo "설정 파일: install/f1tenth_gym_ros/share/f1tenth_gym_ros/launch/gym_bridge.rviz"
echo ""
rviz2 -d install/f1tenth_gym_ros/share/f1tenth_gym_ros/launch/gym_bridge.rviz

#!/bin/bash
# SVG-MPPI 프로젝트 빌드 및 실행 스크립트

echo "=========================================="
echo "SVG-MPPI 시뮬레이션 빌드 및 실행"
echo "=========================================="

# GUI 권한 설정
echo "[1/5] GUI 권한 설정 중..."
xhost +local:docker

# Docker 컨테이너에 진입하여 빌드
echo "[2/5] Docker 컨테이너 진입 중..."
echo ""
echo "컨테이너 내부에서 다음 명령을 실행하세요:"
echo ""
echo "  cd /workspace"
echo "  source /opt/ros/noetic/setup.bash"
echo "  rosdep install -i --from-path src --rosdistro noetic -y"
echo "  catkin build --cmake-args -DCMAKE_BUILD_TYPE=Release -DBUILD_WITH_GPU=OFF"
echo "  source devel/setup.bash"
echo ""
echo "빌드가 완료되면 이 터미널은 유지한 채로,"
echo "다른 터미널에서 './script/launch_simulator.sh'를 실행하세요."
echo ""
echo "그 다음 이 터미널에서 './script/launch_controllers.sh'를 실행하면 됩니다."
echo ""
echo "=========================================="

# Docker 컨테이너 진입
docker run -it --rm \
    --network host \
    --privileged \
    --user developer \
    -e DISPLAY=${DISPLAY} \
    -e QT_X11_NO_MITSHM=1 \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v ${HOME}/.Xauthority:/home/developer/.Xauthority:rw \
    -v ${PWD}:/workspace \
    -w /workspace \
    svg-mppi:latest \
    bash

#!/bin/bash
# 자동으로 시뮬레이션을 실행하는 스크립트

set -e

ROOT_WS=$(cd $(dirname $0) && pwd)
cd $ROOT_WS

echo "=========================================="
echo "SVG-MPPI 시뮬레이션 자동 실행"
echo "=========================================="

# GUI 권한 설정
echo "[1/7] GUI 권한 설정..."
xhost +local:docker

# 맵 파일 준비
echo "[2/7] 맵 파일 준비..."
MAP_NAME=${1:-berlin}
NUM_OBSTACLES=${2:-5}

if [ ! -d "data/map/$MAP_NAME" ]; then
    echo "오류: 맵 데이터가 없습니다: data/map/$MAP_NAME"
    exit 1
fi

cp -f data/map/$MAP_NAME/map.png src/simulator/maps/map.png
cp -f data/map/$MAP_NAME/map.yaml src/simulator/maps/map.yaml
cp -f data/reference_path/$MAP_NAME/opp_ref_path.csv src/simulator/maps/opp_ref_path.csv
echo "  ✓ 맵 파일 복사 완료: $MAP_NAME"

# 프로젝트 빌드 확인
echo "[3/7] 프로젝트 빌드 상태 확인..."
if [ ! -d "devel" ]; then
    echo "  ⚠ 프로젝트가 아직 빌드되지 않았습니다."
    echo "  빌드 컨테이너가 실행 중입니다..."
    echo "  빌드 완료까지 10-20분이 소요될 수 있습니다."
    echo ""
    echo "  빌드 상태 확인: docker logs -f svg_mppi_build"
    echo "  또는 직접 빌드: make bash 후 catkin build"
    echo ""
    read -p "계속 진행하시겠습니까? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    echo "  ✓ 프로젝트 빌드 완료"
fi

# 기존 컨테이너 정리
echo "[4/7] 기존 컨테이너 정리..."
docker rm -f f1tenth_gym_container 2>/dev/null || true
echo "  ✓ 정리 완료"

# 시뮬레이터 Docker 이미지 확인
echo "[5/7] 시뮬레이터 Docker 이미지 확인..."
cd src/simulator
if ! docker images | grep -q f1tenth_gym; then
    echo "  시뮬레이터 이미지 빌드 중..."
    ./build_docker.sh
fi
echo "  ✓ 시뮬레이터 이미지 준비 완료"

# 시뮬레이터 실행
echo "[6/7] 시뮬레이터 실행..."
cd $ROOT_WS
docker run -d --name f1tenth_gym_container --net=host f1tenth_gym $NUM_OBSTACLES
sleep 5
echo "  ✓ 시뮬레이터 컨테이너 시작됨"

# ROS 마스터 확인
echo "[7/7] ROS 마스터 확인..."
if ! rostopic list >/dev/null 2>&1; then
    echo "  ROS 마스터가 실행되지 않았습니다. 호스트에서 roscore를 실행해야 합니다."
    echo "  새 터미널에서: roscore"
    echo ""
    read -p "roscore를 백그라운드로 실행하시겠습니까? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        roscore &
        sleep 3
    fi
fi

# 시뮬레이터 ROS 노드 실행
echo ""
echo "시뮬레이터 ROS 노드 실행..."
source /opt/ros/noetic/setup.bash 2>/dev/null || true
if [ -f "$ROOT_WS/devel/setup.bash" ]; then
    source $ROOT_WS/devel/setup.bash
fi

# 백그라운드로 ROS 노드 실행
nohup roslaunch f1tenth_gym_ros agent_template.launch > /tmp/simulator_ros.log 2>&1 &
SIM_PID=$!
sleep 5
echo "  ✓ 시뮬레이터 ROS 노드 실행됨 (PID: $SIM_PID)"

# 컨트롤러 실행
echo ""
echo "컨트롤러 실행..."
echo "  Docker 컨테이너에서 컨트롤러를 실행합니다..."
echo ""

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
    bash -c "source /opt/ros/noetic/setup.bash && [ -f /workspace/devel/setup.bash ] && source /workspace/devel/setup.bash || true && cd /workspace && ./script/launch_controllers.sh $MAP_NAME default true"

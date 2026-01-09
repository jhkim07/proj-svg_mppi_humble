#!/bin/bash
# 차량 제어 스크립트

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

source /opt/ros/humble/setup.bash
source install/setup.bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}차량 제어 스크립트${NC}"
echo ""
echo "사용법:"
echo "  $0 [명령]"
echo ""
echo "명령:"
echo "  forward  - 직진 (속도 1.0 m/s)"
echo "  left     - 좌회전 (속도 1.0 m/s, 조향각 0.3)"
echo "  right    - 우회전 (속도 1.0 m/s, 조향각 -0.3)"
echo "  stop     - 정지"
echo "  custom   - 사용자 정의 속도/조향각"
echo ""

case "$1" in
    forward)
        echo -e "${YELLOW}직진 중...${NC}"
        ros2 topic pub /drive ackermann_msgs/msg/AckermannDriveStamped "{drive: {speed: 1.0, steering_angle: 0.0}}" --once
        ;;
    left)
        echo -e "${YELLOW}좌회전 중...${NC}"
        ros2 topic pub /drive ackermann_msgs/msg/AckermannDriveStamped "{drive: {speed: 1.0, steering_angle: 0.3}}" --once
        ;;
    right)
        echo -e "${YELLOW}우회전 중...${NC}"
        ros2 topic pub /drive ackermann_msgs/msg/AckermannDriveStamped "{drive: {speed: 1.0, steering_angle: -0.3}}" --once
        ;;
    stop)
        echo -e "${YELLOW}정지 중...${NC}"
        ros2 topic pub /drive ackermann_msgs/msg/AckermannDriveStamped "{drive: {speed: 0.0, steering_angle: 0.0}}" --once
        ;;
    custom)
        if [ -z "$2" ] || [ -z "$3" ]; then
            echo "사용법: $0 custom <속도> <조향각>"
            echo "예: $0 custom 1.5 0.2"
            exit 1
        fi
        echo -e "${YELLOW}사용자 정의 제어: 속도=$2, 조향각=$3${NC}"
        ros2 topic pub /drive ackermann_msgs/msg/AckermannDriveStamped "{drive: {speed: $2, steering_angle: $3}}" --once
        ;;
    *)
        echo "알 수 없는 명령: $1"
        echo "사용 가능한 명령: forward, left, right, stop, custom"
        exit 1
        ;;
esac

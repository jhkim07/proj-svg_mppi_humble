#!/bin/bash
# 시뮬레이션 실행 스크립트
# 시뮬레이터, 맵서버, MPPI 제어기, RViz2 등을 실행

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 워크스페이스 경로
WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$WORKSPACE_DIR/logs"

# 함수: 출력 메시지
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 함수: 기존 프로세스 정리
cleanup_processes() {
    print_info "기존 프로세스 정리 중..."
    pkill -9 -f "ros2 launch|gym_bridge|map_server|local_costmap|reference|mppi|robot_state_publisher|rviz2" 2>/dev/null || true
    # Also stop static transform publisher if started by this script
    if [ -f "$LOG_DIR/static_tf.pid" ]; then
        STATIC_PID=$(cat "$LOG_DIR/static_tf.pid" 2>/dev/null || true)
        if [ -n "$STATIC_PID" ]; then
            kill -9 $STATIC_PID 2>/dev/null || true
            rm -f "$LOG_DIR/static_tf.pid"
        fi
    fi
    # Stop rviz2 if started
    if [ -f "$LOG_DIR/rviz2.pid" ]; then
        RVIZ_PID=$(cat "$LOG_DIR/rviz2.pid" 2>/dev/null || true)
        if [ -n "$RVIZ_PID" ]; then
            kill -9 $RVIZ_PID 2>/dev/null || true
            rm -f "$LOG_DIR/rviz2.pid"
        fi
    fi
    sleep 2
    print_success "프로세스 정리 완료"
}

# Wait until /map is published and (optionally) has transient_local durability
wait_for_map_ready() {
    print_info "맵 퍼블리셔 준비 대기 중 (최대 60초) ..."
    local max_wait=60
    local waited=0
    while [ $waited -lt $max_wait ]; do
        # Try to read one message
        if timeout 2 ros2 topic echo /map --once 2>/dev/null | grep -q "header:"; then
            # check durability
            if ros2 topic info -v /map 2>/dev/null | grep -q "Durability: TRANSIENT_LOCAL"; then
                print_success "/map 퍼블리셔가 준비되었습니다 (TRANSIENT_LOCAL)"
                return 0
            else
                print_warning "/map 퍼블리셔가 발견되었지만 Durability가 TRANSIENT_LOCAL이 아닙니다. 계속 대기합니다..."
            fi
        fi
        echo -n "."
        sleep 2
        waited=$((waited+2))
    done
    print_warning "맵 준비 대기 시간 초과 — 계속 진행합니다 (맵이 이미 발행 중일 수 있음)"
    return 1
}

# 함수: 워크스페이스 소스
source_workspace() {
    print_info "워크스페이스 소스 중..."
    source /opt/ros/humble/setup.bash
    
    if [ -f "$WORKSPACE_DIR/install/setup.bash" ]; then
        source "$WORKSPACE_DIR/install/setup.bash"
        print_success "워크스페이스 소스 완료"
    else
        print_error "install/setup.bash 파일이 없습니다. 먼저 'colcon build'를 실행하세요."
        exit 1
    fi
}

# 함수: 빌드 확인
check_build() {
    print_info "빌드 상태 확인 중..."
    if [ ! -d "$WORKSPACE_DIR/install" ]; then
        print_warning "install 폴더가 없습니다. 빌드를 시작합니다..."
        cd "$WORKSPACE_DIR"
        colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
        source_workspace
    else
        print_success "빌드 확인 완료"
    fi
}

# 함수: 토픽 발행 확인
check_topics_ready() {
    print_info "주요 토픽 발행 확인 중..."
    
    cd "$WORKSPACE_DIR"
    source /opt/ros/humble/setup.bash 2>/dev/null
    source install/setup.bash 2>/dev/null
    
    local max_wait=60  # 최대 60초 대기
    local wait_time=0
    local check_interval=2  # 2초마다 확인
    local topics_ready=false
    
    while [ $wait_time -lt $max_wait ]; do
        local topics_found=0
        local topics_required=3  # 최소 3개 토픽 확인
        
        # /map 토픽 확인
        if timeout 2 ros2 topic info /map 2>&1 | grep -q "Publisher count: [1-9]"; then
            topics_found=$((topics_found + 1))
        fi
        
        # /scan 토픽 확인 (optional, gym_bridge가 시작되면 발행됨)
        if timeout 2 ros2 topic info /scan 2>&1 | grep -q "Publisher count: [1-9]"; then
            topics_found=$((topics_found + 1))
        fi
        
        # /odom 토픽 확인 (optional, gym_bridge가 시작되면 발행됨)
        if timeout 2 ros2 topic info /odom 2>&1 | grep -q "Publisher count: [1-9]"; then
            topics_found=$((topics_found + 1))
        fi
        
        # TF 프레임 확인 (map 프레임이 존재하는지)
        if timeout 2 ros2 run tf2_ros tf2_echo map ego_racecar/base_link 2>&1 | grep -q "At time" 2>/dev/null; then
            topics_found=$((topics_found + 1))
            topics_required=$((topics_required + 1))
        fi
        
        if [ $topics_found -ge 2 ]; then  # 최소 2개 토픽이 발행되면 준비된 것으로 간주
            topics_ready=true
            print_success "주요 토픽이 발행되었습니다 ($topics_found개 확인됨)"
            break
        fi
        
        echo -n "."
        sleep $check_interval
        wait_time=$((wait_time + check_interval))
    done
    
    if [ "$topics_ready" = false ]; then
        print_warning "일부 토픽이 발행되지 않았지만 계속 진행합니다..."
        print_info "시뮬레이션이 아직 초기화 중일 수 있습니다."
    fi
    
    return 0
}

# 함수: 시뮬레이션 실행
run_simulation() {
    print_info "시뮬레이션 실행 중..."
    cd "$WORKSPACE_DIR"
    
    # 로그 디렉토리 생성
    mkdir -p "$LOG_DIR"
    
    # 시뮬레이션 실행 (RViz2 없이)
    print_info "시뮬레이션 launch 파일 실행 중..."
    ros2 launch system_bringup simulation_bringup.launch.py use_rviz:=false > "$LOG_DIR/simulation.log" 2>&1 &
    SIMULATION_PID=$!
    echo $SIMULATION_PID > "$LOG_DIR/simulation.pid"
    print_success "시뮬레이션 실행됨 (PID: $SIMULATION_PID)"
    
    # 시뮬레이션이 시작될 때까지 초기 대기
    print_info "시뮬레이션 초기화 대기 중 (15초)..."
    sleep 15
    
    # 맵 서버 활성화 확인
    print_info "맵 서버 활성화 확인 중..."
    cd "$WORKSPACE_DIR"
    source /opt/ros/humble/setup.bash 2>/dev/null
    source install/setup.bash 2>/dev/null
    
    MAX_WAIT=30
    WAIT_TIME=0
    MAP_READY=false
    
    while [ $WAIT_TIME -lt $MAX_WAIT ]; do
        MAP_STATE=$(timeout 3 ros2 lifecycle get /map_server 2>&1 | grep -oE "active|inactive|unconfigured" || echo "unavailable")
        if echo "$MAP_STATE" | grep -q "active"; then
            # 맵 서버가 활성화되었으면 맵 토픽 확인
            if timeout 3 ros2 topic info /map 2>&1 | grep -q "Publisher count: [1-9]"; then
                MAP_READY=true
                print_success "맵 서버 활성화됨 및 맵 토픽 발행 확인"
                break
            fi
        fi
        echo -n "."
        sleep 2
        WAIT_TIME=$((WAIT_TIME + 2))
    done
    
    if [ "$MAP_READY" = false ]; then
        print_warning "맵 서버 활성화 대기 시간 초과, 계속 진행합니다..."
    fi
    
    # 토픽 발행 확인
    check_topics_ready
}

# 함수: RViz2 실행 (별도 터미널)
run_rviz2() {
    print_info "RViz2 실행 중 (별도 창)..."
    
    # RViz2 설정 파일 경로
    RVIZ_CONFIG="$WORKSPACE_DIR/install/system_bringup/share/system_bringup/rviz/simulation.rviz"
    
    if [ ! -f "$RVIZ_CONFIG" ]; then
        print_warning "RViz2 설정 파일을 찾을 수 없습니다: $RVIZ_CONFIG"
        print_info "기본 설정으로 RViz2를 실행합니다..."
        gnome-terminal --title="RViz2 - Simulation" -- bash -c "cd $WORKSPACE_DIR && source /opt/ros/humble/setup.bash && source install/setup.bash && rviz2 2>&1 | tee $LOG_DIR/rviz2.log; exec bash" &
    else
        print_info "RViz2 설정 파일 사용: $RVIZ_CONFIG"
        gnome-terminal --title="RViz2 - Simulation" -- bash -c "cd $WORKSPACE_DIR && source /opt/ros/humble/setup.bash && source install/setup.bash && rviz2 -d $RVIZ_CONFIG 2>&1 | tee $LOG_DIR/rviz2.log; exec bash" &
    fi
    
    RVIZ2_PID=$!
    echo $RVIZ2_PID > "$LOG_DIR/rviz2.pid"
    print_success "RViz2 실행됨 (PID: $RVIZ2_PID, 별도 창)"
    
    # RViz2가 시작될 때까지 대기
    sleep 3
    
    # 맵이 발행되었는지 확인하여 RViz2가 맵을 받을 수 있도록 함
    print_info "RViz2가 맵을 받을 수 있도록 확인 중..."
    cd "$WORKSPACE_DIR"
    source /opt/ros/humble/setup.bash 2>/dev/null
    source install/setup.bash 2>/dev/null
    
    # 맵 토픽이 발행되고 있는지 확인
    if timeout 5 ros2 topic echo /map --once 2>&1 | grep -q "info:"; then
        print_success "맵 토픽이 발행 중입니다. RViz2가 맵을 받을 수 있습니다."
    else
        print_warning "맵 토픽 확인 실패, RViz2에서 수동으로 맵을 다시 로드해야 할 수 있습니다."
    fi
}

# 함수: 시스템 상태 확인
check_system_status() {
    print_info "시스템 상태 확인 중..."
    
    cd "$WORKSPACE_DIR"
    source /opt/ros/humble/setup.bash
    source install/setup.bash
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📊 시스템 상태"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    
    # 실행 중인 노드 확인
    print_info "실행 중인 노드:"
    NODE_COUNT=$(ros2 node list 2>&1 | wc -l)
    echo "  총 $NODE_COUNT 개"
    ros2 node list 2>&1 | sed 's/^/    /'
    
    echo ""
    print_info "주요 토픽 발행 상태:"
    for topic in /scan /odom /map /drive /local_costmap /reference_waypoint /reference_sdf /ego_racecar/robot_description; do
        if timeout 2 ros2 topic info "$topic" 2>&1 | grep -q "Publisher count"; then
            echo -e "  $topic: ${GREEN}✅ 발행 중${NC}"
        else
            echo -e "  $topic: ${RED}❌ 미발행${NC}"
        fi
    done
    
    echo ""
    print_info "맵 서버 상태:"
    MAP_STATE=$(timeout 2 ros2 lifecycle get /map_server 2>&1 | grep -oE "active|inactive|unconfigured" || echo "unavailable")
    if echo "$MAP_STATE" | grep -q "active"; then
        echo -e "  ${GREEN}✅ 활성화됨${NC} ($MAP_STATE)"
    else
        echo -e "  ${YELLOW}⚠️  상태: $MAP_STATE${NC}"
    fi
    
    echo ""
    print_info "차량 위치:"
    ODOM_MSG=$(timeout 3 ros2 topic echo /odom --once 2>&1)
    if echo "$ODOM_MSG" | grep -q "position:"; then
        echo "$ODOM_MSG" | grep -A 2 "position:" | sed 's/^/    /'
    else
        echo -e "  ${YELLOW}⚠️  차량 위치 정보 없음${NC}"
    fi
}

# 함수: 사용법 출력
usage() {
    echo "사용법: $0 [옵션]"
    echo ""
    echo "옵션:"
    echo "  --no-rviz      RViz2를 실행하지 않음"
    echo "  --check-only   시스템 상태만 확인하고 종료"
    echo "  --clean        기존 프로세스만 정리하고 종료"
    echo "  --help         이 도움말 표시"
    echo ""
    echo "예제:"
    echo "  $0              # 시뮬레이션과 RViz2 실행"
    echo "  $0 --no-rviz    # 시뮬레이션만 실행 (RViz2 없이)"
    echo "  $0 --check-only # 시스템 상태만 확인"
}

# 메인 실행 부분
main() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "🚀 SVG-MPPI 시뮬레이션 실행 스크립트"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    
    # 인자 파싱
    NO_RVIZ=false
    CHECK_ONLY=false
    CLEAN_ONLY=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --no-rviz)
                NO_RVIZ=true
                shift
                ;;
            --check-only)
                CHECK_ONLY=true
                shift
                ;;
            --clean)
                CLEAN_ONLY=true
                shift
                ;;
            --help)
                usage
                exit 0
                ;;
            *)
                print_error "알 수 없는 옵션: $1"
                usage
                exit 1
                ;;
        esac
    done
    
    # 워크스페이스로 이동
    cd "$WORKSPACE_DIR"
    
    # 프로세스 정리
    cleanup_processes
    
    if [ "$CLEAN_ONLY" = true ]; then
        print_success "프로세스 정리 완료"
        exit 0
    fi
    
    # 워크스페이스 소스
    source_workspace
    
    if [ "$CHECK_ONLY" = true ]; then
        check_system_status
        exit 0
    fi
    
    # 빌드 확인
    check_build
    
    # 시뮬레이션 실행
    run_simulation

    # Ensure /map is ready (subscribe-able with correct QoS) before starting RViz
    wait_for_map_ready

    # Start static transform (map -> ego_racecar/base_link) for RViz visualization
    if ! pgrep -f "static_transform_publisher .* map ego_racecar/base_link" >/dev/null 2>&1; then
        print_info "Starting static transform publisher: map -> ego_racecar/base_link"
        ros2 run tf2_ros static_transform_publisher 0 0 0 0 0 0 map ego_racecar/base_link > "$LOG_DIR/static_tf.log" 2>&1 &
        STATIC_TF_PID=$!
        echo $STATIC_TF_PID > "$LOG_DIR/static_tf.pid"
        print_success "Static transform started (PID: $STATIC_TF_PID)"
    else
        print_info "Static transform publisher already running"
    fi

    # RViz2 실행
    if [ "$NO_RVIZ" = false ]; then
        run_rviz2
    fi
    
    # 추가 대기 (모든 노드가 시작될 시간)
    print_info "모든 노드 초기화 대기 중 (5초)..."
    sleep 5
    
    # 시스템 상태 확인
    check_system_status
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "✅ 시뮬레이션 실행 완료!"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "💡 사용 팁:"
    echo "  - 시뮬레이션 로그: $LOG_DIR/simulation.log"
    if [ "$NO_RVIZ" = false ]; then
        echo "  - RViz2 로그: $LOG_DIR/rviz2.log"
        echo "  - RViz2는 별도 창에서 실행 중입니다"
    fi
    echo ""
    echo "  - 시뮬레이션 종료: pkill -f 'ros2 launch'"
    if [ "$NO_RVIZ" = false ]; then
        echo "  - RViz2 종료: RViz2 창을 닫거나 pkill rviz2"
    fi
    echo ""
    echo "  - 상태 확인: $0 --check-only"
    echo "  - 프로세스 정리: $0 --clean"
    echo ""
    echo "📝 RViz2에서 확인할 수 있는 내용:"
    echo "  - Map (맵) - Topic: /map ✅"
    echo "  - RobotModel (차량 모델) - Topic: /ego_racecar/robot_description ✅"
    echo "  - LaserScan (레이저 스캔) - Topic: /scan ✅"
    echo "  - ReferencePath (참조 경로) - Topic: /reference_path ✅"
    echo "  - Odometry (차량 위치) - Topic: /odom ✅"
    echo ""
    echo "🚗 차량이 MPPI 알고리즘에 의해 자동 주행 중입니다!"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
}

# 스크립트 실행
main "$@"

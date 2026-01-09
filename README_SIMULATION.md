# 시뮬레이션 실행 가이드

## 빠른 시작

```bash
# 시뮬레이션 실행 (RViz2 포함)
./run_simulation.sh

# 시뮬레이션만 실행 (RViz2 없이)
./run_simulation.sh --no-rviz

# 시스템 상태 확인
./run_simulation.sh --check-only

# 프로세스 정리
./run_simulation.sh --clean
```

## 스크립트 설명

`run_simulation.sh` 스크립트는 다음을 자동으로 수행합니다:

1. **기존 프로세스 정리**: 실행 중인 ROS 2 노드들을 정리합니다.
2. **빌드 확인**: `install` 폴더가 없으면 자동으로 빌드합니다.
3. **시뮬레이션 실행**: 모든 컴포넌트를 실행합니다:
   - 맵 서버 (Map Server)
   - 시뮬레이터 (Gym Bridge)
   - 로컬 코스트맵 생성기 (Local Costmap Generator)
   - 참조 웨이포인트 로더 (Reference Waypoint Loader)
   - 참조 SDF 생성기 (Reference SDF Generator)
   - MPPI 제어기 (MPPI Controller)
   - 로봇 모델 (Robot State Publisher)
4. **RViz2 실행**: 별도 창에서 RViz2를 실행합니다 (자동 설정 포함).

## RViz2 설정

RViz2는 자동으로 다음 Display가 설정된 상태로 실행됩니다:

- **Grid** (격자)
- **Map** (맵) - Topic: `/map`, QoS: `TransientLocal` ✅
- **RobotModel** (차량 모델) - Topic: `/ego_racecar/robot_description`, TF Prefix: `ego_racecar/` ✅
- **LaserScan** (레이저 스캔) - Topic: `/scan` ✅
- **ReferencePath** (참조 경로) - Topic: `/reference_path` ✅
- **Odometry** (차량 위치) - Topic: `/odom` ✅

Fixed Frame: `map`

## 로그 파일

- 시뮬레이션 로그: `logs/simulation.log`
- RViz2 로그: `logs/rviz2.log`
- 프로세스 PID: `logs/simulation.pid`, `logs/rviz2.pid`

## 종료 방법

```bash
# 시뮬레이션 종료
pkill -f 'ros2 launch'

# RViz2 종료
pkill rviz2

# 또는 스크립트 사용
./run_simulation.sh --clean
```

## 문제 해결

### RViz2에서 맵이 보이지 않는 경우
- QoS 설정 확인: Map Display의 Durability Policy가 `TransientLocal`인지 확인
- 맵 서버 상태 확인: `ros2 lifecycle get /map_server`
- `/map` 토픽 확인: `ros2 topic info /map`

### 시뮬레이션이 실행되지 않는 경우
- 빌드 확인: `colcon build`
- 로그 확인: `logs/simulation.log`
- 프로세스 정리: `./run_simulation.sh --clean`

### RViz2가 별도 창에서 실행되지 않는 경우
- 터미널 에뮬레이터 확인: `gnome-terminal` 또는 `xterm` 설치 필요
- 수동 실행: `rviz2 -d install/system_bringup/share/system_bringup/rviz/simulation.rviz`

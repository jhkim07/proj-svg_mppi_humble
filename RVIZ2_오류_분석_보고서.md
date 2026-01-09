# RViz2 오류 분석 보고서

## 📊 발견된 문제들

### 1. **TF 프레임 문제 (심각)**
- **오류 메시지**: `Invalid frame ID "map" passed to canTransform argument target_frame - frame does not exist`
- **원인**: `map` 프레임이 TF 트리에 존재하지 않음
- **상태**: 
  - `gym_bridge.py`에서 `map -> ego_racecar/base_link` TF를 발행하고 있음
  - 하지만 `map` 프레임 자체가 발행되기 전에 RViz2가 이를 참조하려고 시도함
  - 시뮬레이션이 시작되기 전이나 초기화 중일 수 있음

### 2. **주요 토픽 미발행 (심각)**
- `/scan`: ❌ 미발행 (레이저 스캔 데이터 없음)
- `/odom`: ❌ 미발행 (차량 위치 정보 없음)
- `/ego_racecar/robot_description`: ❌ 미발행 (로봇 모델 정보 없음)
- `/map`: ✅ 발행 중 (Publisher count: 1) - 정상

### 3. **RViz2 설정 파일 (정상)**
- Fixed Frame: ✅ `map`으로 설정됨 (214번 줄)
- Grid Reference Frame: ✅ `<Fixed Frame>` (54번 줄) - 정상 (Fixed Frame을 참조)
- View Target Frame: ✅ `<Fixed Frame>` (270번 줄) - 정상 (Fixed Frame을 참조)
- Map Display QoS: ✅ `TransientLocal` - 정상
- RobotModel Display: ✅ `/ego_racecar/robot_description` 토픽 설정 - 정상
- LaserScan Display: ✅ `/scan` 토픽 설정 - 정상

### 4. **MPPI Controller 경고 (경고)**
- 메시지: `[WARN] [MPPIControllerROS] Not ready: Robot state: 1, Reference SDF: 0, Map: 0`
- 원인: 필요한 데이터가 아직 준비되지 않음
- 영향: 컨트롤러가 아직 동작하지 않을 수 있음

## 🔍 분석 결과

### 메인 화면 분석
RViz2 화면에서 확인할 수 있는 내용:

1. **Fixed Frame 설정**: `map`으로 설정되어 있음
2. **Display 설정**:
   - Grid: 활성화됨 (Reference Frame: `<Fixed Frame>`)
   - Map: 활성화됨 (Topic: `/map`, QoS: `TransientLocal`)
   - RobotModel: 활성화됨 (Topic: `/ego_racecar/robot_description`)
   - LaserScan: 활성화됨 (Topic: `/scan`)
   - ReferencePath: 활성화됨 (Topic: `/reference_path`)
   - Odometry: 활성화됨 (Topic: `/odom`)

### 오류 원인 분석

1. **TF 프레임 문제의 근본 원인**:
   - `map` 프레임은 TF 트리의 루트 프레임으로 사용됨
   - `map` 프레임 자체는 발행할 필요가 없음 (다른 프레임에서 `map`으로의 변환을 발행하면 됨)
   - 하지만 TF 브로드캐스터가 변환을 발행하기 전까지 `map` 프레임은 TF 트리에 존재하지 않음
   - RViz2가 시뮬레이션 초기화 전에 TF 트리를 확인하려고 시도하면 이 오류가 발생할 수 있음

2. **토픽 미발행 문제**:
   - 시뮬레이션이 아직 시작되지 않았거나 초기화 중일 수 있음
   - `gym_bridge.py`가 정상적으로 실행되지 않았을 수 있음
   - 시뮬레이션 환경이 reset되지 않았을 수 있음

## 🛠️ 수정 방안

### 1. TF 프레임 문제 해결
- `gym_bridge.py`에서 초기화 시점에 `map` 프레임을 명시적으로 발행
- 또는 시뮬레이션이 완전히 시작된 후 RViz2를 실행하도록 스크립트 수정

### 2. 토픽 발행 확인
- `gym_bridge.py`의 초기화 로직 확인
- 시뮬레이션 환경 reset 확인
- 로그 파일 확인하여 오류 메시지 확인

### 3. 실행 순서 개선
- 시뮬레이션 시작 후 대기 시간 증가
- 모든 노드가 준비된 후 RViz2 실행
- 토픽 발행 확인 후 RViz2 실행

## 📝 권장 조치 사항

1. **시뮬레이션 시작 후 대기**: 시뮬레이션이 완전히 초기화될 때까지 충분한 대기 시간 제공
2. **토픽 발행 확인**: RViz2 실행 전에 주요 토픽이 발행되고 있는지 확인
3. **TF 트리 확인**: `ros2 run tf2_ros tf2_echo map ego_racecar/base_link` 명령으로 TF 트리 확인
4. **로그 확인**: `logs/simulation.log`와 `logs/rviz2.log` 확인하여 오류 메시지 분석

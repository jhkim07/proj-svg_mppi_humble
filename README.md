# Stein Variational Guided Model Predictive Path Integral Control (SVG-MPPI)

[![Paper](https://img.shields.io/badge/Paper-arXiv:2309.11040-red)](https://arxiv.org/abs/2309.11040)
[![Video](https://img.shields.io/badge/Video-YouTube-blue)](https://www.youtube.com/watch?v=ML_aOYQIDL0)
[![ROS](https://img.shields.io/badge/ROS-2%20Humble-green)](https://docs.ros.org/en/humble/)

이 프로젝트는 ICRA 2024에서 발표된 [Stein Variational Guided Model Predictive Path Integral Control](https://arxiv.org/abs/2309.11040) 논문의 ROS 2 구현입니다. 빠른 기동 차량을 위한 고성능 모델 예측 경로 적분 제어 알고리즘을 제공합니다.

![Overview](docs/assets/overview_svg_mppi.png)

## 📋 프로젝트 소개

SVG-MPPI는 Model Predictive Path Integral (MPPI) 제어 알고리즘에 Stein Variational Gradient Descent (SVGD)를 결합하여 성능을 향상시킨 제어 기법입니다. 이 프로젝트는 F1TENTH 자율주행 경주차를 위한 시뮬레이션 환경에서 SVG-MPPI 알고리즘을 구현하고 테스트합니다.

### 주요 특징

- **고성능 경로 추적**: 빠른 속도에서도 정확한 경로 추적 성능
- **장애물 회피**: 동적 및 정적 장애물을 효과적으로 회피
- **실시간 제어**: 실시간 성능을 위한 최적화된 구현
- **ROS 2 통합**: ROS 2 Humble 기반의 완전한 통합 시스템

## 🖥️ 실행 환경

### 시스템 요구사항

- **운영체제**: Ubuntu 22.04 (Jammy Jellyfish)
- **ROS 버전**: ROS 2 Humble Desktop 또는 Base
- **Python**: Python 3.10
- **메모리**: 최소 4GB RAM (권장: 8GB 이상)
- **디스크 공간**: 최소 10GB 여유 공간

### 지원 환경

- Ubuntu 22.04 (ROS 2 Humble) ✅
- Ubuntu 20.04 (ROS 2 Foxy) - 이전 버전
- Docker 환경 (선택사항)

## 📁 프로젝트 구조

```
proj-svg_mppi_humble/
├── src/                          # 소스 코드
│   ├── custom_msgs/              # 커스텀 메시지 정의
│   │   ├── ackermann_msgs/      # 아커만 스티어링 메시지
│   │   ├── mppi_metrics_msgs/   # MPPI 메트릭 메시지
│   │   └── waypoint_msg/        # 웨이포인트 메시지
│   │
│   ├── mppi_controller/          # ⭐ MPPI 제어기 (핵심 패키지)
│   │   ├── src/                  # C++ 소스 코드
│   │   ├── include/              # 헤더 파일
│   │   ├── config/               # 제어기 설정 파일
│   │   └── launch/               # 런치 파일
│   │
│   ├── local_costmap_generator/  # 로컬 코스트맵 생성기
│   │   ├── src/                  # 레이저 스캔 → 코스트맵 변환
│   │   └── config/               # 코스트맵 설정
│   │
│   ├── reference_sdf_generator/  # 참조 경로 SDF 생성기
│   │   └── src/                  # Signed Distance Field 계산
│   │
│   ├── reference_waypoint_loader/ # 참조 경로 로더
│   │   └── src/                  # CSV 웨이포인트 로드
│   │
│   ├── simulator/                # F1TENTH Gym 시뮬레이터
│   │   ├── scripts/              # Python 스크립트
│   │   │   └── gym_bridge.py    # ⭐ 시뮬레이터-ROS 2 브리지
│   │   ├── f1tenth_gym/          # F1TENTH Gym 환경
│   │   └── maps/                 # 맵 파일 (PNG, YAML)
│   │
│   ├── racecar_model/            # 차량 모델 (URDF/XACRO)
│   │   ├── ego_racecar.xacro    # 자차 모델
│   │   └── opp_racecar.xacro   # 상대차 모델
│   │
│   ├── system_bringup/           # ⭐ 시스템 브링업 패키지
│   │   ├── launch/               # 메인 런치 파일
│   │   │   └── simulation_bringup.launch.py
│   │   └── rviz/                 # RViz2 설정 파일
│   │
│   └── eval/                      # 평가 스크립트
│       └── src/                   # 평가 Python 코드
│
├── data/                          # 데이터 파일
│   ├── map/                       # 맵 파일 (PNG, YAML)
│   ├── reference_path/            # 참조 경로 CSV 파일
│   └── rviz/                      # RViz2 설정 파일
│
├── install_dependencies.sh        # ⭐ 자동 의존성 설치 스크립트
├── run_simulation.sh              # ⭐ 시뮬레이션 실행 스크립트
├── README.md                      # 이 파일
├── README_INSTALL.md              # 상세 설치 가이드
└── README_SIMULATION.md           # 시뮬레이션 실행 가이드
```

### 주요 패키지 설명

| 패키지 | 설명 | 중요도 |
|--------|------|--------|
| **mppi_controller** | SVG-MPPI 제어 알고리즘 구현 | ⭐⭐⭐ |
| **simulator** | F1TENTH Gym 시뮬레이터 및 ROS 2 브리지 | ⭐⭐⭐ |
| **system_bringup** | 전체 시스템 런치 및 설정 | ⭐⭐⭐ |
| **local_costmap_generator** | 레이저 스캔을 코스트맵으로 변환 | ⭐⭐ |
| **reference_sdf_generator** | 참조 경로 SDF 계산 | ⭐⭐ |
| **reference_waypoint_loader** | CSV 웨이포인트 로드 | ⭐⭐ |
| **racecar_model** | 차량 URDF/XACRO 모델 | ⭐⭐ |

## 🚀 빠른 시작

### 1. 의존성 설치

자동 설치 스크립트를 사용하는 것이 가장 간단합니다:

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
chmod +x install_dependencies.sh
./install_dependencies.sh
```

이 스크립트는 다음을 자동으로 설치합니다:
- 시스템 패키지 (build-essential, cmake, python3-dev 등)
- ROS 2 패키지 (nav2, grid_map, pcl, tf2 등)
- Python 패키지 (numpy, matplotlib, f1tenth_gym 등)
- rosdep 의존성

**상세한 설치 가이드**: [README_INSTALL.md](README_INSTALL.md) 참조

### 2. 프로젝트 빌드

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
source /opt/ros/humble/setup.bash
colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
```

### 3. 환경 설정

```bash
source install/setup.bash
```

또는 `~/.bashrc`에 추가:

```bash
echo "source /home/jin/ros_ws/proj-svg_mppi_humble/install/setup.bash" >> ~/.bashrc
source ~/.bashrc
```

## 🎮 시뮬레이션 실행

### 방법 1: 자동 실행 스크립트 (권장)

가장 간단한 방법입니다. 모든 컴포넌트를 자동으로 실행합니다:

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
./run_simulation.sh
```

이 스크립트는 다음을 자동으로 수행합니다:
1. 기존 프로세스 정리
2. 빌드 확인 및 자동 빌드
3. 모든 노드 실행 (맵 서버, 시뮬레이터, 제어기 등)
4. RViz2 자동 실행 (별도 창)

**옵션:**
```bash
# RViz2 없이 실행
./run_simulation.sh --no-rviz

# 시스템 상태만 확인
./run_simulation.sh --check-only

# 프로세스 정리
./run_simulation.sh --clean
```

### 방법 2: Launch 파일 사용

수동으로 런치 파일을 실행할 수 있습니다:

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
source /opt/ros/humble/setup.bash
source install/setup.bash

# 전체 시스템 실행 (RViz2 포함)
ros2 launch system_bringup simulation_bringup.launch.py use_rviz:=true

# RViz2 없이 실행
ros2 launch system_bringup simulation_bringup.launch.py use_rviz:=false
```

### 방법 3: 개별 노드 실행

각 노드를 개별적으로 실행할 수 있습니다:

```bash
# 터미널 1: 맵 서버
ros2 run nav2_map_server map_server --ros-args -p yaml_filename:=data/map/map.yaml

# 터미널 2: 시뮬레이터
ros2 run f1tenth_gym_ros gym_bridge.py

# 터미널 3: 로컬 코스트맵 생성기
ros2 run local_costmap_generator local_costmap_generator_node

# 터미널 4: 참조 웨이포인트 로더
ros2 run reference_waypoint_loader reference_waypoint_loader_node

# 터미널 5: 참조 SDF 생성기
ros2 run reference_sdf_generator reference_sdf_generator_node

# 터미널 6: MPPI 제어기
ros2 run mppi_controller mppi_controller_node

# 터미널 7: RViz2
rviz2 -d install/system_bringup/share/system_bringup/rviz/simulation.rviz
```

**상세한 시뮬레이션 가이드**: [README_SIMULATION.md](README_SIMULATION.md) 참조

## 📊 RViz2 시각화

RViz2는 다음 Display가 자동으로 설정되어 실행됩니다:

- **Grid** (격자)
- **Map** (맵) - Topic: `/map`
- **RobotModel** (차량 모델) - Topic: `/ego_racecar/robot_description`
- **LaserScan** (레이저 스캔) - Topic: `/scan`
- **ReferencePath** (참조 경로) - Topic: `/reference_path`
- **Odometry** (차량 위치) - Topic: `/odom`

Fixed Frame: `map`

## ⚙️ 설정 파일

### MPPI 제어기 설정

제어 파라미터는 다음 파일에서 수정할 수 있습니다:

```bash
src/mppi_controller/config/mppi_controller.yaml
```

주요 파라미터:
- `horizon`: 예측 시간 범위
- `num_samples`: 샘플 수
- `temperature`: 온도 파라미터
- `speed_limit`: 최대 속도
- `steering_limit`: 최대 조향각

### 시뮬레이터 설정

시뮬레이터 설정은 다음 파일에서 수정:

```bash
src/simulator/params.yaml
```

## 🔧 문제 해결

### 빌드 오류

1. **의존성 오류**: rosdep 재실행
   ```bash
   rosdep update
   rosdep install --from-paths src --ignore-src -r -y
   ```

2. **CMake 오류**: CMake 버전 확인 (3.16 이상 필요)
   ```bash
   cmake --version
   ```

### 실행 오류

1. **환경 변수 확인**
   ```bash
   echo $ROS_DISTRO  # humble이어야 함
   source install/setup.bash
   ```

2. **토픽 확인**
   ```bash
   ros2 topic list
   ros2 topic echo /map
   ```

3. **로그 확인**
   ```bash
   tail -f logs/simulation.log
   ```

### RViz2 문제

1. **맵이 보이지 않는 경우**
   - QoS 설정 확인: Map Display의 Durability Policy가 `TransientLocal`인지 확인
   - 맵 서버 상태: `ros2 lifecycle get /map_server`

2. **차량 모델이 보이지 않는 경우**
   - TF 확인: `ros2 run tf2_ros tf2_echo map ego_racecar/base_link`
   - Joint states 확인: `ros2 topic echo /ego_racecar/joint_states`

## 📚 추가 문서

- [상세 설치 가이드](README_INSTALL.md) - 의존성 설치 및 빌드 방법
- [시뮬레이션 실행 가이드](README_SIMULATION.md) - 시뮬레이션 실행 및 문제 해결

## 📖 논문 및 참고 자료

### 논문

```bibtex
@inproceedings{honda2024stein,
  title={Stein Variational Guided Model Predictive Path Integral Control: Proposal and Experiments with Fast Maneuvering Vehicles},
  author={Honda, Kohei and Akai, Naoki and Suzuki, Kosuke and Aoki, Mizuho and Hosogaya, Hirotaka and Okuda, Hiroyuki and Suzuki, Tatsuya},
  booktitle={2024 IEEE International Conference on Robotics and Automation (ICRA)},
  pages={7020--7026},
  year={2024},
  organization={IEEE}
}
```

### 관련 링크

- [논문 (arXiv)](https://arxiv.org/abs/2309.11040)
- [비디오 (YouTube)](https://www.youtube.com/watch?v=ML_aOYQIDL0)
- [F1TENTH 공식 사이트](https://f1tenth.org/)
- [ROS 2 Humble 문서](https://docs.ros.org/en/humble/)

## 📝 라이선스

이 프로젝트는 MIT 라이선스를 따릅니다. 자세한 내용은 각 패키지의 LICENSE 파일을 참조하세요.

## 🤝 기여

이슈나 풀 리퀘스트를 환영합니다! 프로젝트 개선을 위한 제안이나 버그 리포트를 기다립니다.

## 📧 문의

프로젝트 관련 문의사항이 있으시면 이슈를 생성해 주세요.

---

**Note**: 이 프로젝트는 ROS 1 Noetic에서 ROS 2 Humble로 포팅되었습니다. 원본 ROS 1 버전은 [proj-svg_mppi](https://github.com/kohonda/proj-svg_mppi)를 참조하세요.

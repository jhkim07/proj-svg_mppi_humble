# SVG-MPPI ROS 2 Humble 설치 가이드

이 문서는 SVG-MPPI 프로젝트를 ROS 2 Humble 환경에서 실행하기 위한 설치 가이드를 제공합니다.

## 📋 사전 요구사항

### 시스템 요구사항
- **Ubuntu**: 22.04 (Jammy Jellyfish) - ROS 2 Humble 권장
- **메모리**: 최소 4GB RAM (권장: 8GB 이상)
- **디스크 공간**: 최소 10GB 여유 공간

### 필수 소프트웨어
- ROS 2 Humble Desktop 또는 ROS 2 Humble Base
- Python 3.10
- CMake 3.16 이상
- GCC 11 이상

## 🚀 빠른 시작

### 1. ROS 2 Humble 설치

ROS 2 Humble이 설치되어 있지 않은 경우:

```bash
# Ubuntu 22.04
sudo apt update && sudo apt install locales
sudo locale-gen en_US en_US.UTF-8
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8

sudo apt install software-properties-common
sudo add-apt-repository universe

sudo apt update && sudo apt install curl -y
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -
sudo add-apt-repository "deb [arch=$(dpkg --print-architecture)] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main"

sudo apt update
sudo apt install ros-humble-desktop -y

# 환경 설정
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
source ~/.bashrc
```

자세한 내용: [ROS 2 Humble 설치 가이드](https://docs.ros.org/en/humble/Installation/Ubuntu-Install-Debians.html)

### 2. Colcon 빌드 도구 설치

```bash
sudo apt install python3-colcon-common-extensions
```

### 3. 자동 의존성 설치

프로젝트 루트 디렉토리에서:

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
chmod +x install_dependencies.sh
./install_dependencies.sh
```

이 스크립트는 다음을 자동으로 설치합니다:
- 시스템 패키지 (build-essential, cmake, python3-dev 등)
- ROS 2 패키지 (nav2, grid_map, pcl, tf2 등)
- Python 패키지 (numpy, matplotlib, pandas, f1tenth_gym 등)
- rosdep 의존성

### 4. 프로젝트 빌드

```bash
cd /home/jin/ros_ws/proj-svg_mppi_humble
source /opt/ros/humble/setup.bash
colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
```

### 5. 환경 설정

```bash
source install/setup.bash
```

또는 `~/.bashrc`에 추가:

```bash
echo "source /home/jin/ros_ws/proj-svg_mppi_humble/install/setup.bash" >> ~/.bashrc
source ~/.bashrc
```

## 📦 수동 설치 (선택사항)

자동 설치 스크립트를 사용하지 않는 경우:

### 시스템 패키지

```bash
sudo apt-get update
sudo apt-get install -y \
    build-essential \
    cmake \
    git \
    python3-dev \
    python3-pip \
    python3-colcon-common-extensions \
    libomp-dev \
    libeigen3-dev
```

### ROS 2 패키지

```bash
sudo apt-get install -y \
    ros-humble-nav2-map-server \
    ros-humble-grid-map-core \
    ros-humble-grid-map-ros \
    ros-humble-grid-map-msgs \
    ros-humble-grid-map-pcl \
    ros-humble-pcl-ros \
    ros-humble-pcl-conversions \
    ros-humble-laser-geometry \
    ros-humble-tf2-ros \
    ros-humble-tf2-geometry-msgs \
    ros-humble-tf2-eigen \
    ros-humble-robot-state-publisher \
    ros-humble-xacro \
    ros-humble-rviz2 \
    ros-humble-rosbag2 \
    ros-humble-message-filters \
    ros-humble-visualization-msgs
```

### Python 패키지

```bash
python3 -m pip install --user --upgrade pip
python3 -m pip install --user \
    numpy \
    matplotlib \
    pandas \
    PyYAML \
    scipy \
    numba \
    Pillow \
    gym==0.19.0 \
    "numpy<=1.22.0,>=1.18.0" \
    "pyglet<1.5" \
    pyopengl \
    pyopengl-accelerate
```

### F1TENTH Gym 설치

```bash
cd src/simulator/f1tenth_gym
python3 -m pip install --user -e .
```

### rosdep 의존성

```bash
sudo rosdep init
rosdep update
rosdep install --from-paths src --ignore-src -r -y
```

## 🔍 설치 확인

### ROS 2 환경 확인

```bash
source /opt/ros/humble/setup.bash
ros2 --version
```

### Python 패키지 확인

```bash
python3 -c "import numpy; import matplotlib; import gym; print('Python packages OK')"
```

### ROS 2 패키지 확인

```bash
ros2 pkg list | grep -E "nav2|grid_map|pcl|tf2"
```

## 🐛 문제 해결

### 빌드 오류

1. **CMake 오류**: CMake 버전 확인
   ```bash
   cmake --version  # 3.16 이상 필요
   ```

2. **의존성 오류**: rosdep 재실행
   ```bash
   rosdep update
   rosdep install --from-paths src --ignore-src -r -y
   ```

3. **Python 패키지 오류**: pip 업그레이드
   ```bash
   python3 -m pip install --user --upgrade pip
   ```

### 실행 오류

1. **환경 변수 확인**
   ```bash
   echo $ROS_DISTRO  # humble이어야 함
   ```

2. **패키지 경로 확인**
   ```bash
   source install/setup.bash
   ros2 pkg list | grep mppi
   ```

## 📚 추가 리소스

- [ROS 2 Humble 문서](https://docs.ros.org/en/humble/)
- [Colcon 빌드 도구](https://colcon.readthedocs.io/)
- [F1TENTH Gym](https://f1tenth.org/)

## 💡 팁

- 빌드 시간을 단축하려면 `-j` 옵션 사용:
  ```bash
  colcon build --parallel-workers 4
  ```

- 특정 패키지만 빌드:
  ```bash
  colcon build --packages-select mppi_controller
  ```

- 빌드 캐시 정리:
  ```bash
  rm -rf build install log
  colcon build
  ```

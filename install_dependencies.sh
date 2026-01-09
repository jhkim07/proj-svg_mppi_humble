#!/bin/bash

###############################################################################
# SVG-MPPI ROS 2 Humble 자동 의존성 설치 스크립트
# 
# 이 스크립트는 proj-svg_mppi_humble 프로젝트를 실행하기 위한 모든 의존성을
# 자동으로 설치합니다.
#
# 사용법:
#   chmod +x install_dependencies.sh
#   ./install_dependencies.sh
###############################################################################

set -e  # 오류 발생 시 스크립트 중단

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 로그 함수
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

# 프로젝트 루트 디렉토리 확인
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

print_info "프로젝트 디렉토리: $SCRIPT_DIR"

###############################################################################
# 1. ROS 2 Humble 설치 확인
###############################################################################

print_info "ROS 2 Humble 설치 확인 중..."

if [ ! -f "/opt/ros/humble/setup.bash" ]; then
    print_error "ROS 2 Humble이 설치되어 있지 않습니다."
    print_info "ROS 2 Humble 설치 가이드:"
    echo "  https://docs.ros.org/en/humble/Installation/Ubuntu-Install-Debians.html"
    echo ""
    read -p "계속하시겠습니까? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    source /opt/ros/humble/setup.bash
    print_success "ROS 2 Humble이 설치되어 있습니다."
fi

###############################################################################
# 2. 시스템 패키지 업데이트
###############################################################################

print_info "시스템 패키지 업데이트 중..."
sudo apt-get update

###############################################################################
# 3. 기본 빌드 도구 설치
###############################################################################

print_info "기본 빌드 도구 설치 중..."
sudo apt-get install -y \
    build-essential \
    cmake \
    git \
    wget \
    curl \
    python3-dev \
    python3-pip \
    python3-venv \
    python3-colcon-common-extensions \
    libomp-dev \
    libeigen3-dev

print_success "기본 빌드 도구 설치 완료"

###############################################################################
# 4. ROS 2 패키지 설치
###############################################################################

print_info "ROS 2 패키지 설치 중..."

# Nav2 관련
sudo apt-get install -y \
    ros-humble-nav2-map-server \
    ros-humble-nav2-common

# Grid Map 관련
sudo apt-get install -y \
    ros-humble-grid-map-core \
    ros-humble-grid-map-ros \
    ros-humble-grid-map-msgs \
    ros-humble-grid-map-pcl

# PCL 관련
sudo apt-get install -y \
    ros-humble-pcl-ros \
    ros-humble-pcl-conversions \
    libpcl-dev

# Laser 관련
sudo apt-get install -y \
    ros-humble-laser-geometry

# TF2 관련
sudo apt-get install -y \
    ros-humble-tf2-ros \
    ros-humble-tf2-geometry-msgs \
    ros-humble-tf2-eigen

# Robot State Publisher
sudo apt-get install -y \
    ros-humble-robot-state-publisher \
    ros-humble-joint-state-publisher \
    ros-humble-xacro

# RViz2
sudo apt-get install -y \
    ros-humble-rviz2

# Rosbag2
sudo apt-get install -y \
    ros-humble-rosbag2

# Message filters
sudo apt-get install -y \
    ros-humble-message-filters

# Visualization
sudo apt-get install -y \
    ros-humble-visualization-msgs

print_success "ROS 2 패키지 설치 완료"

###############################################################################
# 5. Python 패키지 설치
###############################################################################

print_info "Python 패키지 설치 중..."

# pip 업그레이드
python3 -m pip install --upgrade pip

# 기본 Python 패키지
python3 -m pip install --user \
    numpy \
    matplotlib \
    pandas \
    PyYAML \
    scipy \
    numba \
    Pillow

# F1TENTH Gym 의존성
print_info "F1TENTH Gym Python 패키지 설치 중..."
if [ -d "src/simulator/f1tenth_gym" ]; then
    cd src/simulator/f1tenth_gym
    python3 -m pip install --user \
        gym==0.19.0 \
        "numpy<=1.22.0,>=1.18.0" \
        "Pillow>=9.0.1" \
        "scipy>=1.7.3" \
        "numba>=0.55.2" \
        "pyyaml>=5.3.1" \
        "pyglet<1.5" \
        pyopengl \
        pyopengl-accelerate
    cd "$SCRIPT_DIR"
    print_success "F1TENTH Gym Python 패키지 설치 완료"
else
    print_warning "F1TENTH Gym 디렉토리를 찾을 수 없습니다."
fi

print_success "Python 패키지 설치 완료"

###############################################################################
# 6. rosdep 초기화 및 업데이트
###############################################################################

print_info "rosdep 초기화 및 업데이트 중..."

if [ ! -f "/etc/ros/rosdep/sources.list.d/20-default.list" ]; then
    sudo rosdep init || print_warning "rosdep이 이미 초기화되어 있습니다."
fi

rosdep update || print_warning "rosdep 업데이트 실패 (계속 진행)"

print_success "rosdep 설정 완료"

###############################################################################
# 7. 프로젝트 의존성 설치 (rosdep)
###############################################################################

print_info "프로젝트 ROS 의존성 설치 중..."

if [ -d "src" ]; then
    rosdep install --from-paths src --ignore-src -r -y || {
        print_warning "일부 rosdep 의존성 설치 실패 (수동 확인 필요)"
    }
    print_success "프로젝트 ROS 의존성 설치 완료"
else
    print_warning "src 디렉토리를 찾을 수 없습니다."
fi

###############################################################################
# 8. F1TENTH Gym 설치 (개발 모드)
###############################################################################

print_info "F1TENTH Gym 설치 중..."

if [ -d "src/simulator/f1tenth_gym" ]; then
    cd src/simulator/f1tenth_gym
    if [ -f "setup.py" ]; then
        python3 -m pip install --user -e . || {
            print_warning "F1TENTH Gym 설치 실패 (수동 확인 필요)"
        }
        print_success "F1TENTH Gym 설치 완료"
    else
        print_warning "F1TENTH Gym setup.py를 찾을 수 없습니다."
    fi
    cd "$SCRIPT_DIR"
else
    print_warning "F1TENTH Gym 디렉토리를 찾을 수 없습니다."
fi

###############################################################################
# 9. 빌드 테스트 (선택사항)
###############################################################################

echo ""
print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_info "의존성 설치가 완료되었습니다!"
print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
print_info "다음 단계:"
echo "  1. 프로젝트 빌드:"
echo "     cd $SCRIPT_DIR"
echo "     colcon build"
echo ""
echo "  2. 환경 설정:"
echo "     source install/setup.bash"
echo ""
echo "  3. 시뮬레이션 실행:"
echo "     ./run_simulation.sh"
echo ""
read -p "지금 프로젝트를 빌드하시겠습니까? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "프로젝트 빌드 중..."
    source /opt/ros/humble/setup.bash
    colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
    
    if [ $? -eq 0 ]; then
        print_success "빌드 완료!"
        print_info "환경 설정을 위해 다음 명령어를 실행하세요:"
        echo "  source install/setup.bash"
    else
        print_error "빌드 실패. 로그를 확인하세요."
        exit 1
    fi
fi

print_success "모든 설치가 완료되었습니다!"

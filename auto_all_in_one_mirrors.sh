#!/bin/bash
## Auto All-in-One Mirror Script - 自动配置系统和 Docker 镜像源
## 基于 LinuxMirrors 项目
## License: MIT

set -e

## 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
PLAIN='\033[0m'
BOLD='\033[1m'

## 系统软件源镜像列表
SYSTEM_MIRROR_LIST=(
    "mirrors.aliyun.com"
    "mirrors.tencent.com"
    "mirrors.huaweicloud.com"
    "mirrors.163.com"
    "mirrors.tuna.tsinghua.edu.cn"
    "mirrors.pku.edu.cn"
    "mirrors.zju.edu.cn"
    "mirrors.nju.edu.cn"
    "mirror.sjtu.edu.cn"
    "mirrors.ustc.edu.cn"
)

## Docker Registry 镜像列表
DOCKER_MIRROR_LIST=(
    "docker.1ms.run"
    "dockerproxy.net"
    "docker.m.daocloud.io"
    "docker.1panel.live"
    "registry.cn-hangzhou.aliyuncs.com"
    "registry.cn-shanghai.aliyuncs.com"
    "registry.cn-beijing.aliyuncs.com"
    "mirror.ccs.tencentyun.com"
)

## Docker CE 镜像列表
DOCKER_CE_MIRROR_LIST=(
    "mirrors.aliyun.com/docker-ce"
    "mirrors.tencent.com/docker-ce"
    "mirrors.huaweicloud.com/docker-ce"
    "mirrors.163.com/docker-ce"
    "mirrors.tuna.tsinghua.edu.cn/docker-ce"
    "mirrors.pku.edu.cn/docker-ce"
    "mirrors.zju.edu.cn/docker-ce"
    "mirror.sjtu.edu.cn/docker-ce"
    "mirrors.ustc.edu.cn/docker-ce"
)

## Python pip 镜像列表
PYTHON_PIP_MIRROR_LIST=(
    "pypi.tuna.tsinghua.edu.cn"
    "pypi.mirrors.ustc.edu.cn"
    "mirrors.aliyun.com/pypi"
    "mirrors.tencent.com/pypi"
    "mirrors.huaweicloud.com/pypi"
    "pypi.doubanio.com"
)

## Golang 模块代理列表
GOLANG_PROXY_LIST=(
    "goproxy.cn"
    "goproxy.io"
    "mirrors.aliyun.com/goproxy"
    "mirrors.tencent.com/goproxy"
)

## NodeJS npm 镜像列表
NODEJS_NPM_MIRROR_LIST=(
    "registry.npmmirror.com"
    "mirrors.tencent.com/npm"
    "mirrors.aliyun.com/npm"
    "mirrors.huaweicloud.com/npm"
)

## 系统变量
SYSTEM_NAME=""
SYSTEM_VERSION=""
SYSTEM_PRETTY_NAME=""
PACKAGE_MANAGER=""
ARCHITECTURE=""
DOCKER_CONFIG="/etc/docker/daemon.json"

##############################################################################

function log_info() {
    echo -e "${BLUE}[INFO]${PLAIN} $1"
}

function log_success() {
    echo -e "${GREEN}[SUCCESS]${PLAIN} $1"
}

function log_warn() {
    echo -e "${YELLOW}[WARN]${PLAIN} $1"
}

function log_error() {
    echo -e "${RED}[ERROR]${PLAIN} $1"
}

function print_header() {
    echo -e "${BOLD}========================================${PLAIN}"
    echo -e "${BOLD}  自动镜像源配置脚本${PLAIN}"
    echo -e "${BOLD}  Auto Mirror Configuration${PLAIN}"
    echo -e "${BOLD}========================================${PLAIN}"
    echo ""
}

## 检查 root 权限
function check_root() {
    if [ $UID -ne 0 ]; then
        log_error "请使用 root 权限运行此脚本"
        echo "提示：使用 'sudo -i' 切换到 root 用户"
        exit 1
    fi
}

## 检测系统类型
function detect_system() {
    log_info "正在检测系统类型..."
    
    if [ -f /etc/os-release ]; then
        source /etc/os-release
        SYSTEM_NAME="${ID}"
        SYSTEM_VERSION="${VERSION_ID}"
        SYSTEM_PRETTY_NAME="${PRETTY_NAME}"
    elif [ -f /etc/redhat-release ]; then
        SYSTEM_NAME="rhel"
        SYSTEM_VERSION=$(cat /etc/redhat-release | grep -oE '[0-9]+\.[0-9]+' | head -1)
        SYSTEM_PRETTY_NAME=$(cat /etc/redhat-release)
    else
        log_error "无法识别的系统类型"
        exit 1
    fi
    
    log_success "系统：${SYSTEM_PRETTY_NAME:-$SYSTEM_NAME $SYSTEM_VERSION}"
}

## 检测架构
function detect_arch() {
    ARCHITECTURE=$(uname -m)
    case "${ARCHITECTURE}" in
        x86_64)
            ARCHITECTURE="amd64"
            ;;
        aarch64)
            ARCHITECTURE="arm64"
            ;;
        armv7l)
            ARCHITECTURE="armhf"
            ;;
        i386|i686)
            ARCHITECTURE="i386"
            ;;
    esac
    log_success "架构：${ARCHITECTURE}"
}

## 检测包管理器
function detect_package_manager() {
    log_info "正在检测包管理器..."
    
    if command -v apt &>/dev/null; then
        PACKAGE_MANAGER="apt"
    elif command -v yum &>/dev/null; then
        PACKAGE_MANAGER="yum"
    elif command -v dnf &>/dev/null; then
        PACKAGE_MANAGER="dnf"
    elif command -v pacman &>/dev/null; then
        PACKAGE_MANAGER="pacman"
    elif command -v zypper &>/dev/null; then
        PACKAGE_MANAGER="zypper"
    else
        log_error "未检测到支持的包管理器"
        exit 1
    fi
    
    log_success "包管理器：${PACKAGE_MANAGER}"
}

## 检查 Docker 是否安装
function check_docker_installed() {
    if command -v docker &>/dev/null; then
        log_success "Docker 已安装：$(docker --version)"
        return 0
    else
        log_warn "Docker 未安装"
        return 1
    fi
}

## 检查 Python 是否安装
function check_python_installed() {
    if command -v python3 &>/dev/null || command -v python &>/dev/null; then
        local py_version=$(python3 --version 2>/dev/null || python --version 2>/dev/null)
        log_success "Python 已安装：${py_version}"
        return 0
    else
        log_warn "Python 未安装"
        return 1
    fi
}

## 检查 Golang 是否安装
function check_golang_installed() {
    if command -v go &>/dev/null; then
        log_success "Golang 已安装：$(go version)"
        return 0
    else
        log_warn "Golang 未安装"
        return 1
    fi
}

## 检查 NodeJS 是否安装
function check_nodejs_installed() {
    if command -v node &>/dev/null; then
        log_success "NodeJS 已安装：$(node --version)"
        if command -v npm &>/dev/null; then
            log_success "npm 已安装：$(npm --version)"
        fi
        return 0
    else
        log_warn "NodeJS 未安装"
        return 1
    fi
}

## 测试镜像速度
function test_mirror_speed() {
    local mirror=$1
    local protocol=$2
    local test_url="${protocol}://${mirror}"
    local timeout=5
    local start_time end_time latency
    
    case "${PACKAGE_MANAGER}" in
        apt)
            test_url="${test_url}/${SYSTEM_NAME}/dists/focal/Release"
            if [[ "${SYSTEM_NAME}" == "debian" ]]; then
                test_url="${test_url}/${SYSTEM_NAME}/dists/bullseye/Release"
            fi
            ;;
        yum|dnf)
            test_url="${test_url}/centos/7/os/x86_64/repodata/repomd.xml"
            ;;
        pacman)
            test_url="${test_url}/archlinux/core/os/x86_64/core.db"
            ;;
        *)
            test_url="${test_url}/"
            ;;
    esac
    
    start_time=$(date +%s%N)
    if command -v curl &>/dev/null; then
        curl -s -o /dev/null -m ${timeout} --connect-timeout ${timeout} "${test_url}" 2>/dev/null
    elif command -v wget &>/dev/null; then
        wget -q -O /dev/null --timeout=${timeout} "${test_url}" 2>/dev/null
    else
        echo "99999"
        return
    fi
    end_time=$(date +%s%N)
    
    if [ $? -eq 0 ]; then
        latency=$(( (end_time - start_time) / 1000000 ))
        echo "${latency}"
    else
        echo "99999"
    fi
}

## 测试 Docker Registry 镜像速度
function test_docker_mirror_speed() {
    local mirror=$1
    local timeout=5
    local test_url="https://${mirror}/v2/"
    local start_time end_time latency
    
    start_time=$(date +%s%N)
    if command -v curl &>/dev/null; then
        curl -s -o /dev/null -m ${timeout} --connect-timeout ${timeout} "${test_url}" 2>/dev/null
    elif command -v wget &>/dev/null; then
        wget -q -O /dev/null --timeout=${timeout} "${test_url}" 2>/dev/null
    else
        echo "99999"
        return
    fi
    end_time=$(date +%s%N)
    
    if [ $? -eq 0 ]; then
        latency=$(( (end_time - start_time) / 1000000 ))
        echo "${latency}"
    else
        echo "99999"
    fi
}

## 选择最快的系统镜像
function choose_fastest_system_mirror() {
    log_info "正在测试系统镜像速度..." >&2
    
    local fastest_mirror=""
    local min_latency=99999
    local current_latency
    local protocol="https"
    
    for mirror in "${SYSTEM_MIRROR_LIST[@]}"; do
        current_latency=$(test_mirror_speed "${mirror}" "${protocol}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_mirror="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_mirror}" ]; then
        log_success "最快系统镜像：${fastest_mirror} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认镜像" >&2
        fastest_mirror="mirrors.aliyun.com"
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_mirror}"
}

## 选择最快的 Docker Registry 镜像
function choose_fastest_docker_mirror() {
    log_info "正在测试 Docker Registry 镜像速度..." >&2
    
    local fastest_mirror=""
    local min_latency=99999
    local current_latency
    
    for mirror in "${DOCKER_MIRROR_LIST[@]}"; do
        current_latency=$(test_docker_mirror_speed "${mirror}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_mirror="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_mirror}" ]; then
        log_success "最快 Docker Registry 镜像：${fastest_mirror} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认配置" >&2
        fastest_mirror=""
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_mirror}"
}

## 选择最快的 Docker CE 镜像
function choose_fastest_docker_ce_mirror() {
    log_info "正在测试 Docker CE 镜像速度..." >&2
    
    local fastest_mirror=""
    local min_latency=99999
    local current_latency
    
    for mirror in "${DOCKER_CE_MIRROR_LIST[@]}"; do
        current_latency=$(test_docker_mirror_speed "${mirror}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_mirror="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_mirror}" ]; then
        log_success "最快 Docker CE 镜像：${fastest_mirror} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认配置" >&2
        fastest_mirror=""
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_mirror}"
}

## 测试 Python pip 镜像速度
function test_python_mirror_speed() {
    local mirror=$1
    local timeout=5
    local test_url="https://${mirror}/simple/requests/"
    local start_time end_time latency
    
    start_time=$(date +%s%N)
    if command -v curl &>/dev/null; then
        curl -s -o /dev/null -m ${timeout} --connect-timeout ${timeout} "${test_url}" 2>/dev/null
    elif command -v wget &>/dev/null; then
        wget -q -O /dev/null --timeout=${timeout} "${test_url}" 2>/dev/null
    else
        echo "99999"
        return
    fi
    end_time=$(date +%s%N)
    
    if [ $? -eq 0 ]; then
        latency=$(( (end_time - start_time) / 1000000 ))
        echo "${latency}"
    else
        echo "99999"
    fi
}

## 选择最快的 Python pip 镜像
function choose_fastest_python_mirror() {
    log_info "正在测试 Python pip 镜像速度..." >&2
    
    local fastest_mirror=""
    local min_latency=99999
    local current_latency
    
    for mirror in "${PYTHON_PIP_MIRROR_LIST[@]}"; do
        current_latency=$(test_python_mirror_speed "${mirror}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_mirror="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_mirror}" ]; then
        log_success "最快 Python pip 镜像：${fastest_mirror} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认配置" >&2
        fastest_mirror="pypi.tuna.tsinghua.edu.cn"
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_mirror}"
}

## 测试 Golang 代理速度
function test_golang_proxy_speed() {
    local mirror=$1
    local timeout=5
    local test_url="https://${mirror}/github.com/gin-gonic/gin/@v/list"
    local start_time end_time latency
    
    start_time=$(date +%s%N)
    if command -v curl &>/dev/null; then
        curl -s -o /dev/null -m ${timeout} --connect-timeout ${timeout} "${test_url}" 2>/dev/null
    elif command -v wget &>/dev/null; then
        wget -q -O /dev/null --timeout=${timeout} "${test_url}" 2>/dev/null
    else
        echo "99999"
        return
    fi
    end_time=$(date +%s%N)
    
    if [ $? -eq 0 ]; then
        latency=$(( (end_time - start_time) / 1000000 ))
        echo "${latency}"
    else
        echo "99999"
    fi
}

## 选择最快的 Golang 代理
function choose_fastest_golang_proxy() {
    log_info "正在测试 Golang 代理速度..." >&2
    
    local fastest_proxy=""
    local min_latency=99999
    local current_latency
    
    for mirror in "${GOLANG_PROXY_LIST[@]}"; do
        current_latency=$(test_golang_proxy_speed "${mirror}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_proxy="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_proxy}" ]; then
        log_success "最快 Golang 代理：${fastest_proxy} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认配置" >&2
        fastest_proxy="goproxy.cn"
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_proxy}"
}

## 测试 NodeJS npm 镜像速度
function test_nodejs_mirror_speed() {
    local mirror=$1
    local timeout=5
    local test_url="https://${mirror}/express"
    local start_time end_time latency
    
    start_time=$(date +%s%N)
    if command -v curl &>/dev/null; then
        curl -s -o /dev/null -m ${timeout} --connect-timeout ${timeout} "${test_url}" 2>/dev/null
    elif command -v wget &>/dev/null; then
        wget -q -O /dev/null --timeout=${timeout} "${test_url}" 2>/dev/null
    else
        echo "99999"
        return
    fi
    end_time=$(date +%s%N)
    
    if [ $? -eq 0 ]; then
        latency=$(( (end_time - start_time) / 1000000 ))
        echo "${latency}"
    else
        echo "99999"
    fi
}

## 选择最快的 NodeJS npm 镜像
function choose_fastest_nodejs_mirror() {
    log_info "正在测试 NodeJS npm 镜像速度..." >&2
    
    local fastest_mirror=""
    local min_latency=99999
    local current_latency
    
    for mirror in "${NODEJS_NPM_MIRROR_LIST[@]}"; do
        current_latency=$(test_nodejs_mirror_speed "${mirror}")
        
        if [ "${current_latency}" != "99999" ] && [ "${current_latency}" -lt "${min_latency}" ]; then
            min_latency="${current_latency}"
            fastest_mirror="${mirror}"
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${GREEN}${current_latency}ms${PLAIN}" >&2
        else
            echo -e "  ${CYAN}${mirror}${PLAIN}: ${YELLOW}超时${PLAIN}" >&2
        fi
    done
    
    if [ -n "${fastest_mirror}" ]; then
        log_success "最快 NodeJS npm 镜像：${fastest_mirror} (${min_latency}ms)" >&2
    else
        log_warn "所有镜像均超时，使用默认配置" >&2
        fastest_mirror="registry.npmmirror.com"
    fi
    
    # 只返回纯结果，不包含日志信息
    echo "${fastest_mirror}"
}

## 备份原有软件源
function backup_sources() {
    log_info "正在备份原有软件源..."
    local backup_dir="/etc/apt/sources.list.d.backup.$(date +%Y%m%d%H%M%S)"
    
    case "${PACKAGE_MANAGER}" in
        apt)
            if [ -f /etc/apt/sources.list ]; then
                cp /etc/apt/sources.list /etc/apt/sources.list.bak.$(date +%Y%m%d%H%M%S)
                log_success "已备份 /etc/apt/sources.list"
            fi
            if [ -d /etc/apt/sources.list.d ]; then
                mkdir -p "${backup_dir}"
                cp -r /etc/apt/sources.list.d/* "${backup_dir}/" 2>/dev/null || true
                log_success "已备份 /etc/apt/sources.list.d"
            fi
            ;;
        yum|dnf)
            if [ -d /etc/yum.repos.d ]; then
                mkdir -p "${backup_dir}"
                cp -r /etc/yum.repos.d/* "${backup_dir}/" 2>/dev/null || true
                log_success "已备份 /etc/yum.repos.d"
            fi
            ;;
        pacman)
            if [ -f /etc/pacman.d/mirrorlist ]; then
                cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.bak.$(date +%Y%m%d%H%M%S)
                log_success "已备份 /etc/pacman.d/mirrorlist"
            fi
            ;;
    esac
}

## 配置 APT 源 (Debian/Ubuntu)
function configure_apt_mirrors() {
    local mirror=$1
    log_info "正在配置 APT 软件源..."
    
    local codename=""
    local version_id=""
    if [[ "${SYSTEM_NAME}" == "ubuntu" ]]; then
        codename=$(lsb_release -cs 2>/dev/null || echo "focal")
    elif [[ "${SYSTEM_NAME}" == "debian" ]]; then
        codename=$(lsb_release -cs 2>/dev/null || cat /etc/os-release | grep VERSION_CODENAME | cut -d= -f2)
        version_id=$(cat /etc/os-release | grep VERSION_ID | cut -d= -f2 | tr -d '"')
        codename=${codename:-bookworm}
    elif [[ "${SYSTEM_NAME}" == "linuxmint" ]]; then
        codename=$(lsb_release -cs 2>/dev/null || echo "jammy")
    else
        codename="focal"
    fi
    
    if [[ "${SYSTEM_NAME}" == "debian" ]]; then
        local major_version=$(echo "${version_id}" | cut -d. -f1)
        local components="main contrib non-free"
        local security_components="main contrib non-free"
        
        if [ "${major_version}" -ge 12 ] 2>/dev/null; then
            components="main contrib non-free non-free-firmware"
            security_components="main contrib non-free non-free-firmware"
        fi
        
        cat > /etc/apt/sources.list <<EOF
# Generated by auto_mirror.sh on $(date)
deb https://${mirror}/debian ${codename} ${components}
deb https://${mirror}/debian ${codename}-updates ${components}
deb https://${mirror}/debian-security ${codename}-security ${security_components}
# deb-src https://${mirror}/debian ${codename} ${components}
# deb-src https://${mirror}/debian ${codename}-updates ${components}
# deb-src https://${mirror}/debian-security ${codename}-security ${security_components}
EOF
    else
        local components="main restricted universe multiverse"
        cat > /etc/apt/sources.list <<EOF
# Generated by auto_mirror.sh on $(date)
deb https://${mirror}/${SYSTEM_NAME} ${codename} ${components}
deb https://${mirror}/${SYSTEM_NAME} ${codename}-security ${components}
deb https://${mirror}/${SYSTEM_NAME} ${codename}-updates ${components}
# deb-src https://${mirror}/${SYSTEM_NAME} ${codename} ${components}
# deb-src https://${mirror}/${SYSTEM_NAME} ${codename}-security ${components}
# deb-src https://${mirror}/${SYSTEM_NAME} ${codename}-updates ${components}
EOF
    fi
    
    log_success "已配置 APT 软件源为：${mirror}"
    
    apt-get update
    log_success "APT 源更新完成"
}

## 配置 YUM/DNF 源 (CentOS/RHEL/Fedora)
function configure_yum_mirrors() {
    local mirror=$1
    log_info "正在配置 YUM/DNF 软件源..."
    
    cd /etc/yum.repos.d
    
    case "${SYSTEM_NAME}" in
        centos)
            if [ -f CentOS-Base.repo ]; then
                sed -i "s|mirror.centos.org|${mirror}|g" CentOS-Base.repo
                sed -i "s|#baseurl=http|baseurl=https|g" CentOS-Base.repo
                sed -i "s|mirrorlist=|#mirrorlist=|g" CentOS-Base.repo
            fi
            ;;
        rocky)
            if [ -f rocky.repo ]; then
                sed -i "s|dl.rockylinux.org|${mirror}|g" rocky.repo
                sed -i "s|#baseurl=http|baseurl=https|g" rocky.repo
                sed -i "s|mirrorlist=|#mirrorlist=|g" rocky.repo
            fi
            ;;
        almalinux)
            if [ -f almalinux.repo ]; then
                sed -i "s|repo.almalinux.org|${mirror}|g" almalinux.repo
                sed -i "s|# baseurl=https|baseurl=https|g" almalinux.repo
                sed -i "s|mirrorlist=|#mirrorlist=|g" almalinux.repo
            fi
            ;;
        fedora)
            if [ -f fedora.repo ]; then
                sed -i "s|download.example/pub/fedora/linux|${mirror}/fedora|g" fedora.repo
                sed -i "s|#baseurl=http|baseurl=https|g" fedora.repo
                sed -i "s|metalink=|#metalink=|g" fedora.repo
            fi
            ;;
        *)
            log_warn "未适配的 RedHat 系系统，尝试通用配置"
            for repo in *.repo; do
                [ -f "$repo" ] || continue
                sed -i "s|#baseurl=http|baseurl=https|g" "$repo"
                sed -i "s|mirrorlist=|#mirrorlist=|g" "$repo"
            done
            ;;
    esac
    
    log_success "已配置 YUM/DNF 软件源为：${mirror}"
    
    if command -v dnf &>/dev/null; then
        dnf makecache
    else
        yum makecache
    fi
    log_success "YUM/DNF 源更新完成"
}

## 配置 Pacman 源 (Arch Linux)
function configure_pacman_mirrors() {
    local mirror=$1
    log_info "正在配置 Pacman 软件源..."
    
    cat > /etc/pacman.d/mirrorlist <<EOF
# Generated by auto_mirror.sh on $(date)
Server = https://${mirror}/archlinux/\$repo/os/\$arch
EOF
    
    log_success "已配置 Pacman 软件源为：${mirror}"
    
    pacman -Sy
    log_success "Pacman 源更新完成"
}

## 配置 Docker Registry 镜像加速
function configure_docker_registry_mirrors() {
    local mirror=$1
    
    log_info "正在配置 Docker Registry 镜像加速..."
    
    mkdir -p /etc/docker
    
    if [ -f "${DOCKER_CONFIG}" ]; then
        cp "${DOCKER_CONFIG}" "${DOCKER_CONFIG}.bak.$(date +%Y%m%d%H%M%S)"
        log_info "已备份原配置文件"
    fi
    
    if [ -n "${mirror}" ]; then
        cat > "${DOCKER_CONFIG}" <<EOF
{
    "registry-mirrors": [
        "https://${mirror}"
    ],
    "exec-opts": ["native.cgroupdriver=systemd"],
    "log-driver": "json-file",
    "log-opts": {
        "max-size": "100m"
    },
    "storage-driver": "overlay2"
}
EOF
        log_success "已配置 Docker Registry 镜像：${mirror}"
    else
        log_warn "未提供有效的镜像地址"
        return 1
    fi
    
    if systemctl is-active --quiet docker; then
        log_info "正在重启 Docker 服务..."
        systemctl daemon-reload
        systemctl restart docker
        log_success "Docker 服务已重启"
    else
        log_warn "Docker 服务未运行，跳过重启"
    fi
}

## 安装 Docker Engine
function install_docker_engine() {
    local mirror=$1
    
    log_info "正在安装 Docker Engine..."
    
    case "${PACKAGE_MANAGER}" in
        apt)
            apt-get update
            apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
            
            mkdir -p /etc/apt/keyrings
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg 2>/dev/null || \
            curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg 2>/dev/null || \
            log_warn "无法添加 Docker GPG 密钥"
            
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://${mirror}/linux/ubuntu $(lsb_release -cs) stable" | \
            tee /etc/apt/sources.list.d/docker.list > /dev/null
            
            apt-get update
            apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        yum|dnf)
            yum-config-manager --add-repo https://${mirror}/linux/centos/docker-ce.repo 2>/dev/null || \
            {
                cat > /etc/yum.repos.d/docker-ce.repo <<EOF
[docker-ce-stable]
name=Docker CE Stable - ${mirror}
baseurl=https://${mirror}/linux/\$releasever/\$basearch/stable
enabled=1
gpgcheck=1
gpgkey=https://${mirror}/linux/gpg
EOF
            }
            
            if command -v dnf &>/dev/null; then
                dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            else
                yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            fi
            ;;
        *)
            log_error "不支持的包管理器：${PACKAGE_MANAGER}"
            return 1
            ;;
    esac
    
    log_success "Docker Engine 安装完成"
    
    systemctl enable docker
    systemctl start docker
    log_success "Docker 服务已启动"
}

## 配置 Python pip 镜像源
function configure_python_mirror() {
    local mirror=$1
    
    if command -v python3 &>/dev/null; then
        local python_user_config="$(python3 -c 'import os; print(os.path.expanduser("~"))' 2>/dev/null)/.pip/pip.conf"
        mkdir -p "$(dirname "${python_user_config}")"
        cat > "${python_user_config}" <<EOF
[global]
index-url = https://${mirror}/simple
trusted-host = ${mirror}
EOF
        log_success "已配置 Python3 pip 镜像：${mirror}"
    fi
    
    if [ -w /etc ]; then
        cat > /etc/pip.conf <<EOF
[global]
index-url = https://${mirror}/simple
trusted-host = ${mirror}
EOF
        log_success "已配置全局 pip.conf：${mirror}"
    fi
}

## 配置 Golang 代理
function configure_golang_proxy() {
    local proxy=$1
    
    ## 去除可能存在的换行符和空格
    proxy=$(echo "${proxy}" | tr -d '[:space:]')
    
    if command -v go &>/dev/null; then
        ## 使用 go env -w 配置，确保值正确
        go env -w GOPROXY="https://${proxy},direct"
        go env -w GOSUMDB="sum.golang.org"
        go env -w GOPRIVATE=""
        log_success "已配置 Golang 代理：${proxy}"
    fi
    
    if [ -w /etc/profile.d ]; then
        cat > /etc/profile.d/goproxy.sh <<EOF
export GOPROXY="https://${proxy},direct"
export GOSUMDB="sum.golang.org"
export GOPRIVATE=""
EOF
        log_success "已配置全局 Golang 代理：${proxy}"
    fi
}

## 配置 NodeJS npm 镜像源
function configure_nodejs_mirror() {
    local mirror=$1
    
    log_info "正在配置 NodeJS npm 镜像源..."
    
    if command -v npm &>/dev/null; then
        npm config set registry "https://${mirror}/"
        log_success "已配置 npm 镜像：${mirror}"
    fi
    
    if command -v yarn &>/dev/null; then
        yarn config set registry "https://${mirror}/"
        log_success "已配置 yarn 镜像：${mirror}"
    fi
    
    if [ -w /root ]; then
        cat > /root/.npmrc <<EOF
registry = https://${mirror}/
EOF
        log_success "已配置 /root/.npmrc：${mirror}"
    fi
    
    if [ -d /home ]; then
        for home_dir in /home/*; do
            if [ -d "${home_dir}" ]; then
                cat > "${home_dir}/.npmrc" <<EOF
registry = https://${mirror}/
EOF
                chown $(basename "${home_dir}"):$(basename "${home_dir}") "${home_dir}/.npmrc" 2>/dev/null || true
            fi
        done
        log_success "已配置用户 .npmrc 文件"
    fi
}

## 显示配置结果
function show_result() {
    echo ""
    log_info "配置结果:"
    echo "  - 操作系统：${SYSTEM_PRETTY_NAME:-$SYSTEM_NAME $SYSTEM_VERSION}"
    echo "  - 架构：${ARCHITECTURE}"
    echo "  - 包管理器：${PACKAGE_MANAGER}"
    
    if [ -n "${FASTEST_SYSTEM_MIRROR}" ]; then
        echo "  - 系统镜像源：${FASTEST_SYSTEM_MIRROR}"
    fi
    
    if [ -n "${FASTEST_DOCKER_MIRROR}" ]; then
        echo "  - Docker Registry 镜像：${FASTEST_DOCKER_MIRROR}"
    fi
    
    if [ -n "${FASTEST_PYTHON_MIRROR}" ]; then
        echo "  - Python pip 镜像：${FASTEST_PYTHON_MIRROR}"
    fi
    
    if [ -n "${FASTEST_GOLANG_PROXY}" ]; then
        echo "  - Golang 代理：${FASTEST_GOLANG_PROXY}"
    fi
    
    if [ -n "${FASTEST_NODEJS_MIRROR}" ]; then
        echo "  - NodeJS npm 镜像：${FASTEST_NODEJS_MIRROR}"
    fi
    
    if command -v docker &>/dev/null; then
        echo "  - Docker 版本：$(docker --version)"
        echo "  - Docker 状态：$(systemctl is-active docker 2>/dev/null || echo '未运行')"
        
        if [ -f "${DOCKER_CONFIG}" ]; then
            echo "  - Docker 配置文件：${DOCKER_CONFIG}"
        fi
    fi
    
    if command -v python3 &>/dev/null || command -v python &>/dev/null; then
        local py_ver=$(python3 --version 2>/dev/null || python --version 2>/dev/null)
        echo "  - Python: ${py_ver}"
        if [ -f /etc/pip.conf ]; then
            echo "  - pip 配置：/etc/pip.conf"
        fi
    fi
    
    if command -v go &>/dev/null; then
        echo "  - Golang: $(go version)"
        local goproxy=$(go env GOPROXY 2>/dev/null)
        echo "  - GOPROXY: ${goproxy}"
    fi
    
    if command -v node &>/dev/null; then
        echo "  - NodeJS: $(node --version)"
        if command -v npm &>/dev/null; then
            local npm_registry=$(npm config get registry 2>/dev/null)
            echo "  - npm registry: ${npm_registry}"
        fi
    fi
}

## 主菜单
function show_menu() {
    echo -e "${BOLD}请选择要执行的操作:${PLAIN}"
    echo "  1) 仅配置系统软件源"
    echo "  2) 仅配置 Docker 镜像源"
    echo "  3) 配置系统源 + Docker 源（推荐）"
    echo "  4) 配置系统源 + 安装 Docker"
    echo "  5) 配置 Python pip 镜像源"
    echo "  6) 配置 Golang 模块代理"
    echo "  7) 配置 NodeJS npm 镜像源"
    echo "  8) 配置所有开发语言源（Python+Golang+NodeJS）"
    echo "  9) 配置全部镜像源（系统+Docker+ 开发语言）"
    echo "  10) 退出"
    echo ""
}

## 处理命令行参数和倒计时
function handle_args_with_countdown() {
    ## 检查是否通过命令行参数传入选项
    if [ -n "$1" ]; then
        case "$1" in
            [1-9]|10)
                choice="$1"
                log_info "使用命令行参数：选项 ${choice}"
                return 0
                ;;
            *)
                log_warn "无效的命令行参数：$1，将使用默认选项"
                ;;
        esac
    fi
    
    ## 显示菜单并倒计时
    show_menu
    
    local countdown=10
    local default_choice="9"
    
    echo -ne "${YELLOW}请在 ${countdown} 秒内选择（默认选项 9 - 配置全部镜像源）：${PLAIN} "
    
    while [ ${countdown} -gt 0 ]; do
        echo -ne "\r${YELLOW}请在 ${countdown} 秒内选择（默认选项 9 - 配置全部镜像源）：${PLAIN} "
        
        ## 使用 read -t 实现超时（读取一行）
        if read -t 1 input; then
            ## 去除前后空格
            input=$(echo "${input}" | tr -d '[:space:]')
            
            if [[ -n "${input}" ]]; then
                if [[ "${input}" =~ ^[1-9]$|^10$ ]]; then
                    choice="${input}"
                    log_info "您选择了选项：${choice}"
                    return 0
                else
                    log_warn "无效的输入：${input}，请重新输入 (1-10)"
                    echo -ne "${YELLOW}请在 ${countdown} 秒内选择（默认选项 9 - 配置全部镜像源）：${PLAIN} "
                fi
            fi
        fi
        
        ((countdown--))
    done
    
    echo ""
    choice="${default_choice}"
    log_info "超时，自动选择默认选项：${choice}"
}

## 主函数
function main() {
    print_header
    
    check_root
    detect_system
    detect_arch
    detect_package_manager
    
    local docker_installed=false
    if check_docker_installed; then
        docker_installed=true
    fi
    
    ## 处理命令行参数和倒计时（传递所有参数）
    handle_args_with_countdown "$@"
    
    case "${choice}" in
        1)
            echo ""
            FASTEST_SYSTEM_MIRROR=$(choose_fastest_system_mirror)
            echo ""
            backup_sources
            
            case "${PACKAGE_MANAGER}" in
                apt)
                    configure_apt_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                yum|dnf)
                    configure_yum_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                pacman)
                    configure_pacman_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                *)
                    log_error "暂不支持的包管理器：${PACKAGE_MANAGER}"
                    exit 1
                    ;;
            esac
            
            show_result
            ;;
        2)
            echo ""
            FASTEST_DOCKER_MIRROR=$(choose_fastest_docker_mirror)
            
            if [ -n "${FASTEST_DOCKER_MIRROR}" ]; then
                echo ""
                configure_docker_registry_mirrors "${FASTEST_DOCKER_MIRROR}"
            fi
            
            show_result
            ;;
        3)
            echo ""
            FASTEST_SYSTEM_MIRROR=$(choose_fastest_system_mirror)
            echo ""
            FASTEST_DOCKER_MIRROR=$(choose_fastest_docker_mirror)
            
            echo ""
            backup_sources
            
            case "${PACKAGE_MANAGER}" in
                apt)
                    configure_apt_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                yum|dnf)
                    configure_yum_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                pacman)
                    configure_pacman_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                *)
                    log_error "暂不支持的包管理器：${PACKAGE_MANAGER}"
                    exit 1
                    ;;
            esac
            
            if [ -n "${FASTEST_DOCKER_MIRROR}" ]; then
                echo ""
                configure_docker_registry_mirrors "${FASTEST_DOCKER_MIRROR}"
            fi
            
            show_result
            ;;
        4)
            echo ""
            FASTEST_SYSTEM_MIRROR=$(choose_fastest_system_mirror)
            echo ""
            FASTEST_DOCKER_CE_MIRROR=$(choose_fastest_docker_ce_mirror)
            
            echo ""
            backup_sources
            
            case "${PACKAGE_MANAGER}" in
                apt)
                    configure_apt_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                yum|dnf)
                    configure_yum_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                pacman)
                    configure_pacman_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                *)
                    log_error "暂不支持的包管理器：${PACKAGE_MANAGER}"
                    exit 1
                    ;;
            esac
            
            if [ -n "${FASTEST_DOCKER_CE_MIRROR}" ]; then
                echo ""
                install_docker_engine "${FASTEST_DOCKER_CE_MIRROR}"
                
                FASTEST_DOCKER_MIRROR=$(choose_fastest_docker_mirror)
                if [ -n "${FASTEST_DOCKER_MIRROR}" ]; then
                    configure_docker_registry_mirrors "${FASTEST_DOCKER_MIRROR}"
                fi
            fi
            
            show_result
            ;;
        5)
            echo ""
            check_python_installed
            FASTEST_PYTHON_MIRROR=$(choose_fastest_python_mirror)
            if [ -n "${FASTEST_PYTHON_MIRROR}" ]; then
                echo ""
                configure_python_mirror "${FASTEST_PYTHON_MIRROR}"
            fi
            show_result
            ;;
        6)
            echo ""
            check_golang_installed
            FASTEST_GOLANG_PROXY=$(choose_fastest_golang_proxy)
            if [ -n "${FASTEST_GOLANG_PROXY}" ]; then
                echo ""
                configure_golang_proxy "${FASTEST_GOLANG_PROXY}"
            fi
            show_result
            ;;
        7)
            echo ""
            check_nodejs_installed
            FASTEST_NODEJS_MIRROR=$(choose_fastest_nodejs_mirror)
            if [ -n "${FASTEST_NODEJS_MIRROR}" ]; then
                echo ""
                configure_nodejs_mirror "${FASTEST_NODEJS_MIRROR}"
            fi
            show_result
            ;;
        8)
            echo ""
            check_python_installed
            FASTEST_PYTHON_MIRROR=$(choose_fastest_python_mirror)
            echo ""
            check_golang_installed
            FASTEST_GOLANG_PROXY=$(choose_fastest_golang_proxy)
            echo ""
            check_nodejs_installed
            FASTEST_NODEJS_MIRROR=$(choose_fastest_nodejs_mirror)
            
            echo ""
            if [ -n "${FASTEST_PYTHON_MIRROR}" ]; then
                configure_python_mirror "${FASTEST_PYTHON_MIRROR}"
            fi
            if [ -n "${FASTEST_GOLANG_PROXY}" ]; then
                configure_golang_proxy "${FASTEST_GOLANG_PROXY}"
            fi
            if [ -n "${FASTEST_NODEJS_MIRROR}" ]; then
                configure_nodejs_mirror "${FASTEST_NODEJS_MIRROR}"
            fi
            show_result
            ;;
        9)
            echo ""
            FASTEST_SYSTEM_MIRROR=$(choose_fastest_system_mirror)
            echo ""
            FASTEST_DOCKER_MIRROR=$(choose_fastest_docker_mirror)
            echo ""
            check_python_installed
            FASTEST_PYTHON_MIRROR=$(choose_fastest_python_mirror)
            echo ""
            check_golang_installed
            FASTEST_GOLANG_PROXY=$(choose_fastest_golang_proxy)
            echo ""
            check_nodejs_installed
            FASTEST_NODEJS_MIRROR=$(choose_fastest_nodejs_mirror)
            
            echo ""
            backup_sources
            
            case "${PACKAGE_MANAGER}" in
                apt)
                    configure_apt_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                yum|dnf)
                    configure_yum_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                pacman)
                    configure_pacman_mirrors "${FASTEST_SYSTEM_MIRROR}"
                    ;;
                *)
                    log_error "暂不支持的包管理器：${PACKAGE_MANAGER}"
                    exit 1
                    ;;
            esac
            
            if [ -n "${FASTEST_DOCKER_MIRROR}" ]; then
                echo ""
                configure_docker_registry_mirrors "${FASTEST_DOCKER_MIRROR}"
            fi
            if [ -n "${FASTEST_PYTHON_MIRROR}" ]; then
                echo ""
                configure_python_mirror "${FASTEST_PYTHON_MIRROR}"
            fi
            if [ -n "${FASTEST_GOLANG_PROXY}" ]; then
                echo ""
                configure_golang_proxy "${FASTEST_GOLANG_PROXY}"
            fi
            if [ -n "${FASTEST_NODEJS_MIRROR}" ]; then
                echo ""
                configure_nodejs_mirror "${FASTEST_NODEJS_MIRROR}"
            fi
            show_result
            ;;
        10)
            log_info "退出脚本"
            exit 0
            ;;
        *)
            log_error "无效的选项"
            exit 1
            ;;
    esac
    
    echo ""
    echo -e "${GREEN}========================================${PLAIN}"
    echo -e "${GREEN}  配置完成！${PLAIN}"
    echo -e "${GREEN}========================================${PLAIN}"
    echo ""
}

## 运行主函数
main "$@"

# 自动镜像源配置脚本

基于 [LinuxMirrors](https://linuxmirrors.cn) 项目的自动化工具，支持自动检测系统类型、软件类型，并配置最快的国内镜像源。

## 功能特性

- 自动检测 Linux 系统类型（Debian/Ubuntu/CentOS/Fedora/Arch/openSUSE 等）
- 自动检测包管理器（apt/yum/dnf/pacman/zypper）
- 自动检测系统架构
- 网络测速选择最快镜像
- Docker Registry 和 Docker CE 镜像配置
- Python pip 镜像源配置
- Golang 模块代理配置
- NodeJS npm/yarn 镜像源配置
- 智能倒计时等待功能

## 快速开始

```bash
# 赋予执行权限
chmod +x auto_all_in_one_mirrors.sh

# 运行脚本（需要 root 权限）
sudo ./auto_all_in_one_mirrors.sh

# 直接指定选项（跳过倒计时）
sudo ./auto_all_in_one_mirrors.sh 9
```

## 菜单选项

```
1) 仅配置系统软件源
2) 仅配置 Docker 镜像源
3) 配置系统源 + Docker 源（推荐）
4) 配置系统源 + 安装 Docker
5) 配置 Python pip 镜像源
6) 配置 Golang 模块代理
7) 配置 NodeJS npm 镜像源
8) 配置所有开发语言源（Python+Golang+NodeJS）
9) 配置全部镜像源（系统+Docker+开发语言）[默认]
10) 退出
```

## 使用方式

### 交互式模式（默认）

```bash
sudo ./auto_all_in_one_mirrors.sh
```

- 显示菜单并启动 9 秒倒计时
- 可以在倒计时期间输入选项（1-10）
- 超时后自动选择默认选项 9

### 命令行参数模式

```bash
sudo ./auto_all_in_one_mirrors.sh 9
```

- 直接通过参数指定选项
- 跳过倒计时，立即执行
- 适合脚本自动化调用

## 支持的镜像源

### 系统软件源

| 镜像站 | 地址 |
|--------|------|
| 阿里云 | mirrors.aliyun.com |
| 腾讯云 | mirrors.tencent.com |
| 华为云 | mirrors.huaweicloud.com |
| 网易 | mirrors.163.com |
| 清华大学 | mirrors.tuna.tsinghua.edu.cn |
| 北京大学 | mirrors.pku.edu.cn |
| 浙江大学 | mirrors.zju.edu.cn |
| 南京大学 | mirrors.nju.edu.cn |
| 上海交大 | mirror.sjtu.edu.cn |
| 中科大 | mirrors.ustc.edu.cn |

### Python pip

| 镜像站 | 地址 |
|--------|------|
| 清华大学 | pypi.tuna.tsinghua.edu.cn |
| 中科大 | pypi.mirrors.ustc.edu.cn |
| 阿里云 | mirrors.aliyun.com/pypi |
| 腾讯云 | mirrors.tencent.com/pypi |
| 华为云 | mirrors.huaweicloud.com/pypi |
| 豆瓣 | pypi.doubanio.com |

### Golang

| 镜像站 | 地址 |
|--------|------|
| 七牛云 | goproxy.cn |
| goproxy.io | goproxy.io |
| 阿里云 | mirrors.aliyun.com/goproxy |
| 腾讯云 | mirrors.tencent.com/goproxy |

### NodeJS npm

| 镜像站 | 地址 |
|--------|------|
| npmmirror | registry.npmmirror.com |
| 腾讯云 | mirrors.tencent.com/npm |
| 阿里云 | mirrors.aliyun.com/npm |
| 华为云 | mirrors.huaweicloud.com/npm |

### Docker Registry

| 镜像站 | 地址 |
|--------|------|
| 1ms.run | docker.1ms.run |
| DockerProxy | dockerproxy.net |
| DaoCloud | docker.m.daocloud.io |
| 1Panel | docker.1panel.live |
| 阿里云杭州 | registry.cn-hangzhou.aliyuncs.com |
| 阿里云上海 | registry.cn-shanghai.aliyuncs.com |
| 阿里云北京 | registry.cn-beijing.aliyuncs.com |
| 腾讯云 | mirror.ccs.tencentyun.com |

## 配置文件位置

### Python pip

- 用户配置：`~/.pip/pip.conf`
- 全局配置：`/etc/pip.conf`

```ini
[global]
index-url = https://pypi.tuna.tsinghua.edu.cn/simple
trusted-host = pypi.tuna.tsinghua.edu.cn
```

### Golang

- 环境变量：`GOPROXY`、`GOSUMDB`、`GOPRIVATE`
- 全局配置：`/etc/profile.d/goproxy.sh`

```bash
export GOPROXY="https://goproxy.cn,direct"
export GOSUMDB="sum.golang.org"
export GOPRIVATE=""
```

### NodeJS npm

- 用户配置：`~/.npmrc`
- 全局配置：`/root/.npmrc` 和所有 `/home/*/.npmrc`

```
registry = https://registry.npmmirror.com/
```

### Docker

- 配置文件：`/etc/docker/daemon.json`

```json
{
  "registry-mirrors": ["https://docker.1ms.run"]
}
```

## 使用示例

### 配置全部镜像源

```bash
# 自动模式（9秒后自动选择选项9）
sudo ./auto_all_in_one_mirrors.sh

# 直接指定选项
sudo ./auto_all_in_one_mirrors.sh 9
```

### 仅配置开发语言环境

```bash
sudo ./auto_all_in_one_mirrors.sh 8
```

### 仅配置 Python 源

```bash
sudo ./auto_all_in_one_mirrors.sh 5
```

### 配置系统源 + Docker 源

```bash
sudo ./auto_all_in_one_mirrors.sh 3
```

### 批量部署

```bash
for server in server1 server2 server3; do
    ssh $server "sudo /path/to/auto_all_in_one_mirrors.sh 9"
done
```

## 支持的系统

| 系统 | 版本 |
|------|------|
| Debian | 10, 11, 12+ |
| Ubuntu | 18.04, 20.04, 22.04, 24.04+ |
| CentOS | 7, 8, Stream 9 |
| Fedora | 35+ |
| Rocky Linux | 8, 9 |
| AlmaLinux | 8, 9 |
| Arch Linux | Rolling |
| openSUSE | Leap, Tumbleweed |

## 注意事项

1. **需要 root 权限**：脚本需要以 root 用户运行
2. **自动备份**：脚本会自动备份原有配置文件
3. **网络测速**：脚本会测试各镜像源速度并自动选择最快的
4. **兼容性**：支持主流 Linux 发行版和开发语言版本

## 故障排除

### 测速超时

如果所有镜像源都超时，脚本会使用默认配置。

### 配置未生效

检查配置文件是否存在：

```bash
# Python
cat /etc/pip.conf

# Golang
go env GOPROXY

# NodeJS
npm config get registry

# Docker
cat /etc/docker/daemon.json
```

### 权限错误

确保使用 root 权限运行：

```bash
sudo -i
./auto_all_in_one_mirrors.sh
```

### APT 源错误

如果遇到 `Malformed entry` 错误，请确保：
- 系统版本正确检测（检查 `/etc/os-release`）
- 镜像源地址格式正确

## 技术细节

### Debian 版本适配

- Debian 11 及以下：`main contrib non-free`
- Debian 12+：`main contrib non-free non-free-firmware`
- Security 源路径：`debian-security`

### 镜像测速原理

使用 curl/wget 测试连接延迟，选择响应最快的镜像源。

### 日志输出分离

选择函数的日志输出重定向到标准错误（stderr），确保返回值只包含镜像地址。

## License

MIT License

## 相关链接

- [LinuxMirrors 官网](https://linuxmirrors.cn)
- [清华大学开源软件镜像站](https://mirrors.tuna.tsinghua.edu.cn)
- [阿里云开源镜像站](https://developer.aliyun.com/mirror)
- [npmmirror (淘宝 npm 镜像)](https://npmmirror.com)
- [Go Proxy China](https://goproxy.cn)

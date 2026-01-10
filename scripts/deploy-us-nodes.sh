#!/bin/bash

# ============================================================================
# 美国节点部署脚本
# 支持一键部署 Shadowsocks/Vmess/Trojan 节点
# 适用于 AWS/Google Cloud/阿里云/自建服务器
# ============================================================================

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# 默认配置
DEFAULT_SSH_PORT=22
DEFAULT_SS_PORT=8388
DEFAULT_VMESS_PORT=443
DEFAULT_TROJAN_PORT=443

echo -e "${BLUE}╔════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     美国代理节点部署脚本                       ║${NC}"
echo -e "${BLUE}║     支持 SS/Vmess/Trojan/SSR                   ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════╝${NC}"
echo ""

# 检查root权限
check_root() {
  if [[ $EUID -ne 0 ]]; then
     echo -e "${RED}❌ 错误: 此脚本需要root权限运行${NC}"
     echo -e "${YELLOW}请使用 sudo 运行此脚本${NC}"
     exit 1
  fi
}

# 检查系统类型
check_os() {
  if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS=$NAME
    VER=$VERSION_ID
  elif [[ -f /etc/redhat-release ]]; then
    OS="CentOS"
    VER=$(grep -oE '[0-9]+\.[0-9]+' /etc/redhat-release | cut -d. -f1)
  else
    OS=$(uname -s)
    VER=$(uname -r)
  fi
  
  echo -e "${GREEN}✅ 检测到系统: ${OS} ${VER}${NC}"
}

# 更新系统
update_system() {
  echo -e "${YELLOW}📦 正在更新系统...${NC}"
  
  case $OS in
    *Ubuntu*|*Debian*)
      apt-get update -y
      apt-get upgrade -y
      apt-get install -y wget curl git ufw unzip net-tools cron
      ;;
    *CentOS*|*Red\\Hat*)
      yum update -y
      yum install -y epel-release
      yum install -y wget curl git firewalld unzip net-tools cronie
      ;;
    *)
      echo -e "${RED}❌ 不支持的操作系统${NC}"
      exit 1
      ;;
  esac
  
  echo -e "${GREEN}✅ 系统更新完成${NC}"
}

# 检查端口占用
check_port() {
  local port=$1
  if netstat -tuln | grep -q ":${port} "; then
    echo -e "${RED}❌ 警告: 端口 ${port} 已被占用${NC}"
    return 1
  fi
  return 0
}

# 配置防火墙
setup_firewall() {
  echo -e "${CYAN}🔥 配置防火墙...${NC}"
  
  case $OS in
    *Ubuntu*|*Debian*)
      ufw allow ${DEFAULT_SSH_PORT}/tcp
      ufw allow ${DEFAULT_SS_PORT}/tcp
      ufw allow ${DEFAULT_SS_PORT}/udp
      ufw allow ${DEFAULT_VMESS_PORT}/tcp
      ufw allow ${DEFAULT_TROJAN_PORT}/tcp
      ufw allow 80/tcp
      ufw allow 443/tcp
      ufw allow 8388:8499/tcp
      ufw allow 8388:8499/udp
      ufw --force enable
      ;;
    *CentOS*|*Red\\Hat*)
      systemctl enable firewalld
      systemctl start firewalld
      firewall-cmd --permanent --add-port=${DEFAULT_SSH_PORT}/tcp
      firewall-cmd --permanent --add-port=${DEFAULT_SS_PORT}/tcp
      firewall-cmd --permanent --add-port=${DEFAULT_SS_PORT}/udp
      firewall-cmd --permanent --add-port=${DEFAULT_VMESS_PORT}/tcp
      firewall-cmd --permanent --add-port=${DEFAULT_TROJAN_PORT}/tcp
      firewall-cmd --permanent --add-service=http
      firewall-cmd --permanent --add-service=https
      firewall-cmd --permanent --add-port=8388-8499/tcp
      firewall-cmd --permanent --add-port=8388-8499/udp
      firewall-cmd --reload
      ;;
  esac
  
  echo -e "${GREEN}✅ 防火墙配置完成${NC}"
}

# 生成随机密码
gen_password() {
  openssl rand -base64 32 | tr -d '=+/' | cut -c1-16
}

# 生成UUID
gen_uuid() {
  if command -v uuidgen &> /dev/null; then
    uuidgen
  else
    cat /proc/sys/kernel/random/uuid
  fi
}

# 检查并安装必要工具
install_tools() {
  echo -e "${YELLOW}🔧 检查并安装必要工具...${NC}"
  
  # 安装Docker (可选)
  if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}📦 Docker未安装，是否安装?(y/n)${NC}"
    read -r install_docker
    if [[ $install_docker =~ ^[Yy]$ ]]; then
      curl -fsSL https://get.docker.com -o get-docker.sh
      sh get-docker.sh
      systemctl start docker
      systemctl enable docker
      rm get-docker.sh
    fi
  fi
  
  # 安装acme.sh (用于SSL证书)
  if [[ ! -d "$HOME/.acme.sh" ]]; then
    echo -e "${YELLOW}📜 安装acme.sh (Let's Encrypt)${NC}"
    curl https://get.acme.sh | sh
    source "$HOME/.acme.sh/acme.sh.env"
  fi
  
  echo -e "${GREEN}✅ 工具安装完成${NC}"
}

# 安装并配置Shadowsocks
install_shadowsocks() {
  echo -e "${PURPLE}📡 安装 Shadowsocks...${NC}"
  
  # 检查是否已安装
  if command -v ss-server &> /dev/null; then
    echo -e "${YELLOW}⚠️  Shadowsocks 已安装${NC}"
    read -p "是否重新安装? (y/n): " reinstall
    [[ ! $reinstall =~ ^[Yy]$ ]] && return 0
  fi
  
  case $OS in
    *Ubuntu*|*Debian*)
      apt-get install -y shadowsocks-libev
      ;;
    *CentOS*|*Red\\\Hat*)
      yum install -y epel-release
      yum install -y shadowsocks-libev
      ;;
  esac
  
  # 生成配置文件
  SS_PASSWORD=$(gen_password)
  SS_PORT=${DEFAULT_SS_PORT}
  
  mkdir -p /etc/shadowsocks-libev
  cat > /etc/shadowsocks-libev/config.json << EOF
{
    "server":"0.0.0.0",
    "server_port":$SS_PORT,
    "password":"$SS_PASSWORD",
    "timeout":300,
    "method":"aes-256-gcm",
    "fast_open":true,
    "mode":"tcp_and_udp"
}
EOF

  # 配置systemd服务
  cat > /etc/systemd/system/shadowsocks-libev.service << EOF
[Unit]
Description=Shadowsocks-libev Default Server Service
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/ss-server -c /etc/shadowsocks-libev/config.json
Restart=on-failure
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

  # 启动服务
  systemctl daemon-reload
  systemctl enable shadowsocks-libev
  systemctl restart shadowsocks-libev
  
  # 创建客户端配置文件
  mkdir -p /opt/proxy-configs
  cat > /opt/proxy-configs/shadowsocks-client.json << EOF
{
  "server": "$(curl -s ipv4.icanhazip.com)",
  "server_port": $SS_PORT,
  "password": "$SS_PASSWORD",
  "method": "aes-256-gcm",
  "remarks": "US-SS-Node"
}
EOF

  echo -e "${GREEN}✅ Shadowsocks 安装完成${NC}"
  echo -e "${CYAN}📊 配置信息:${NC}"
  echo "  密码: $SS_PASSWORD"
  echo "  端口: $SS_PORT"
  echo "  加密方式: aes-256-gcm"
  echo "  服务器地址: $(curl -s ipv4.icanhazip.com)"
}

# 安装并配置Vmess (V2Ray)
install_vmess() {
  echo -e "${BLUE}🚀 安装 Vmess (V2Ray)...${NC}"
  
  # 检查是否已安装
  if [[ -f "/usr/bin/v2ray" ]] || [[ -f "/usr/local/bin/v2ray" ]]; then
    echo -e "${YELLOW}⚠️  V2Ray 已安装${NC}"
    read -p "是否重新安装? (y/n): " reinstall
    [[ ! $reinstall =~ ^[Yy]$ ]] && return 0
  fi
  
  # 使用官方脚本安装V2Ray
  bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)
  
  # 生成配置
  VMESS_UUID=$(gen_uuid)
  VMESS_PORT=${DEFAULT_VMESS_PORT}
  VMESS_DOMAIN=${VMESS_DOMAIN:="vmess.$(curl -s ipv4.icanhazip.com).nip.io"}
  
  # 生成V2Ray配置
  mkdir -p /usr/local/etc/v2ray
  cat > /usr/local/etc/v2ray/config.json << EOF
{
  "inbounds": [
    {
      "port": $VMESS_PORT,
      "protocol": "vmess",
      "settings": {
        "clients": [
          {
            "id": "$VMESS_UUID",
            "alterId": 0
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": {
          "path": "/${VMESS_UUID}"
        }
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "settings": {}
    }
  ]
}
EOF

  # 启动V2Ray
  systemctl enable v2ray
  systemctl restart v2ray
  
  # 生成客户端配置
  cat > /opt/proxy-configs/vmess-client.json << EOF
{
  "v": "2",
  "ps": "US-Vmess-Node",
  "add": "$(curl -s ipv4.icanhazip.com)",
  "port": "$VMESS_PORT",
  "id": "$VMESS_UUID",
  "aid": "0",
  "scy": "auto",
  "net": "ws",
  "type": "none",
  "host": "",
  "path": "/${VMESS_UUID}",
  "tls": "",
  "sni": "",
  "alpn": ""
}
EOF

  echo -e "${GREEN}✅ Vmess 安装完成${NC}"
  echo -e "${CYAN}📊 配置信息:${NC}"
  echo "  UUID: $VMESS_UUID"
  echo "  端口: $VMESS_PORT"
  echo "  传输协议: WebSocket"
  echo "  WebSocket路径: /${VMESS_UUID}"
  echo "  服务器地址: $(curl -s ipv4.icanhazip.com)"
}

# 安装并配置Trojan
install_trojan() {
  echo -e "${GREEN}🔒 安装 Trojan...${NC}"
  
  # 检查是否已安装
  if command -v trojan &> /dev/null; then
    echo -e "${YELLOW}⚠️  Trojan 已安装${NC}"
    read -p "是否重新安装? (y/n): " reinstall
    [[ ! $reinstall =~ ^[Yy]$ ]] && return 0
  fi
  
  read -p "请输入域名 (例如: example.com): " DOMAIN
  if [[ -z "$DOMAIN" ]]; then
    echo -e "${RED}❌ 错误: 需要提供域名${NC}"
    return 1
  fi
  
  # 安装Trojan
  bash <(curl -sL https://raw.githubusercontent.com/trojan-gfw/trojan-quickstart/master/trojan-quickstart.sh)
  
  TROJAN_PASSWORD=$(gen_password)
  TROJAN_PORT=${DEFAULT_TROJAN_PORT}
  
  # 配置SSL证书
  echo -e "${YELLOW}📜 配置SSL证书...${NC}"
  
  # 检查80端口
  if check_port 80; then
    # 使用acme.sh申请证书
    "$HOME/.acme.sh/acme.sh" --issue -d "$DOMAIN" --standalone
    
    # 生成Trojan配置
    cat > /usr/local/etc/trojan/config.json << EOF
{
    "run_type": "server",
    "local_addr": "0.0.0.0",
    "local_port": $TROJAN_PORT,
    "remote_addr": "127.0.0.1",
    "remote_port": 80,
    "password": [
        "$TROJAN_PASSWORD"
    ],
    "ssl": {
        "cert": "$HOME/.acme.sh/${DOMAIN}_ecc/fullchain.cer",
        "key": "$HOME/.acme.sh/${DOMAIN}_ecc/${DOMAIN}.key",
        "key_password": "",
        "cipher": "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:DHE-RSA-AES128-GCM-SHA256:DHE-RSA-AES256-GCM-SHA384",
        "cipher_tls13": "TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_256_GCM_SHA384",
        "prefer_server_cipher": true,
        "alpn": [
            "http/1.1"
        ],
        "reuse_session": true,
        "session_ticket": false,
        "session_timeout": 600,
        "plain_http_response": "",
        "curves": "",
        "dhparam": ""
    },
    "tcp": {
        "prefer_ipv4": false,
        "no_delay": true,
        "keep_alive": true,
        "reuse_port": false,
        "fast_open": false,
        "fast_open_qlen": 20
    },
    "mysql": {
        "enabled": false,
        "server_addr": "127.0.0.1",
        "server_port": 3306,
        "database": "trojan",
        "username": "trojan",
        "password": ""
    }
}
EOF

  else
    echo -e "${RED}❌ 错误: 80端口被占用，无法申请证书${NC}"
    return 1
  fi
  
  # 启动Trojan
  systemctl enable trojan
  systemctl restart trojan
  
  # 生成客户端配置
  cat > /opt/proxy-configs/trojan-client.json << EOF
{
  "run_type": "client",
  "local_addr": "127.0.0.1",
  "local_port": 1080,
  "remote_addr": "$DOMAIN",
  "remote_port": $TROJAN_PORT,
  "password": [
      "$TROJAN_PASSWORD"
  ],
  "ssl": {
      "verify": true,
      "verify_hostname": true,
      "cert": "",
      "cipher": "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256:ECDHE-ECDSA-AES128-SHA:ECDHE-RSA-AES128-SHA:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES256-SHA:ECDHE-RSA-AES256-SHA:DHE-RSA-AES128-SHA256:DHE-RSA-AES256-SHA256:AES128-GCM-SHA256:AES256-GCM-SHA384:AES128-SHA256:AES256-SHA256:AES128-SHA:AES256-SHA:DES-CBC3-SHA",
      "cipher_tls13": "TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_256_GCM_SHA384",
      "sni": "$DOMAIN",
      "alpn": [
          "http/1.1"
      ],
      "reuse_session": true,
      "session_ticket": false,
      "curves": ""
  },
  "tcp": {
      "no_delay": true,
      "keep_alive": true,
      "reuse_port": false,
      "fast_open": false,
      "fast_open_qlen": 20
  }
}
EOF

  # 生成URL格式
  cat > /opt/proxy-configs/trojan-url.txt << EOF
trojan://${TROJAN_PASSWORD}@${DOMAIN}:${TROJAN_PORT}?sni=${DOMAIN}&peer=${DOMAIN}#Trojan-US-Node
EOF

  echo -e "${GREEN}✅ Trojan 安装完成${NC}"
  echo -e "${CYAN}📊 配置信息:${NC}"
  echo "  密码: $TROJAN_PASSWORD"
  echo "  端口: $TROJAN_PORT"
  echo "  域名: $DOMAIN"
  echo "  服务器地址: $(curl -s ipv4.icanhazip.com)"
}

# 安装并配置SSR (可选)
install_ssr() {
  echo -e "${YELLOW}🎭 安装 SSR (ShadowsocksR)...${NC}"
  echo -e "${YELLOW}注意: SSR已停止维护，建议使用SS或Vmess${NC}"
  
  read -p "是否继续安装SSR? (y/n): " install_ssr_confirm
  [[ ! $install_ssr_confirm =~ ^[Yy]$ ]] && return 0
  
  # 安装SSR (使用Docker方式)
  if command -v docker &> /dev/null; then
    SSR_PASSWORD=$(gen_password)
    docker run -d \
      --name shadowsocksr \
      --restart always \
      -p 8388:8388 \
      -p 8388:8388/udp \
      teddysun/shadowsocks-r \
      -p 8388 \
      -k $SSR_PASSWORD \
      -m aes-256-cfb \
      -o tls1.2_ticket_auth \
      -O auth_aes128_md5
    
    echo -e "${GREEN}✅ SSR (Docker) 安装完成${NC}"
    echo "  密码: $SSR_PASSWORD"
    echo "  端口: 8388"
  else
    echo -e "${RED}❌ Docker未安装，跳过SSR安装${NC}"
  fi
}

# 安装BBR加速
install_bbr() {
  echo -e "${PURPLE}🚀 安装 BBR 加速...${NC}"
  
  # 检查内核版本 (需要4.9+)
  kernel_version=$(uname -r | cut -d'.' -f1,2)
  if (( $(echo "$kernel_version >= 4.9" | bc -l) )); then
    # 检查BBR是否已启用
    if lsmod | grep -q "tcp_bbr"; then
      echo -e "${GREEN}✅ BBR已启用${NC}"
    else
      # 启用BBR
      cat >> /etc/sysctl.conf << EOF

# BBR加速配置
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
EOF
      sysctl -p
      echo -e "${GREEN}✅ BBR已启用，重启后生效${NC}"
    fi
  else
    echo -e "${YELLOW}⚠️  内核版本过低，无法启用BBR${NC}"
  fi
}

# 生成所有配置汇总
generate_summary() {
  echo -e "${BLUE}📋 生成配置汇总...${NC}"
  
  mkdir -p /opt/proxy-configs/
  
  cat > /opt/proxy-configs/README.txt << EOF
================================================
美国节点配置汇总 - $(date)
================================================

服务器IP: $(curl -s ipv4.icanhazip.com)
服务器域名: ${DOMAIN:-"未设置"}

================================================
Shadowsocks (SS)
================================================
服务器: $(curl -s ipv4.icanhazip.com)
端口: $SS_PORT
密码: $SS_PASSWORD
加密方式: aes-256-gcm
协议: SS / SS + Obfs + TLS

Clash配置:
  - name: "US-SS-1"
    type: ss
    server: "$(curl -s ipv4.icanhazip.com)"
    port: $SS_PORT
    cipher: "aes-256-gcm"
    password: "$SS_PASSWORD"

Shadowrocket链接:
ss://$(echo -n "aes-256-gcm:$SS_PASSWORD" | base64 | tr -d '\\n')@$(curl -s ipv4.icanhazip.com):$SS_PORT#US-SS-1

================================================
Vmess (V2Ray)
================================================
服务器: $(curl -s ipv4.icanhazip.com)
端口: $VMESS_PORT
UUID: $VMESS_UUID
额外ID (alterId): 0
传输方式: WebSocket (ws)
路径: /${VMESS_UUID}

Clash配置:
  - name: "US-Vmess-1"
    type: vmess
    server: "$(curl -s ipv4.icanhazip.com)"
    port: $VMESS_PORT
    uuid: "$VMESS_UUID"
    alterId: 0
    cipher: "auto"
    network: "ws"
    tls: false
    ws-path: "/${VMESS_UUID}"

Shadowrocket链接 (Base64编码):
vmess://$(echo -n "{\"v\":\"2\",\"ps\":\"US-Vmess-1\",\"add\":\"$(curl -s ipv4.icanhazip.com)\",\"port\":\"$VMESS_PORT\",\"id\":\"$VMESS_UUID\",\"aid\":\"0\",\"scy\":\"auto\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"\",\"path\":\"/ ${VMESS_UUID}\",\"tls\":\"\",\"sni\":\"\",\"alpn\":\"\"}" | base64 | tr -d '\\n')

================================================
Trojan
================================================
服务器: ${DOMAIN:-"未配置"}
IP: $(curl -s ipv4.icanhazip.com)
端口: $TROJAN_PORT
密码: $TROJAN_PASSWORD
SNI: $DOMAIN

Clash配置:
  - name: "US-Trojan-1"
    type: trojan
    server: "${DOMAIN:-"$(curl -s ipv4.icanhazip.com)"}"
    port: $TROJAN_PORT
    password: "$TROJAN_PASSWORD"
    sni: "${DOMAIN:-"$(curl -s ipv4.icanhazip.com)"}"

Shadowrocket链接:
trojan://$TROJAN_PASSWORD@${DOMAIN:-"$(curl -s ipv4.icanhazip.com)"}:$TROJAN_PORT?sni=${DOMAIN:-"$(curl -s ipv4.icanhazip.com)"}#US-Trojan-1

================================================
SSR (如已安装)
================================================
安装方式: Docker (如已安装)
端口: 8388
(SS不推荐使用，建议使用SS/Vmess/Trojan)

================================================
客户端使用说明
================================================

Clash:
  1. 下载配置文件: /opt/proxy-configs/clash-config.yaml
  2. 导入Clash客户端
  3. 启用配置

Shadowrocket (iOS):
  1. 复制配置链接
  2. 打开Shadowrocket
  3. 点击 "+" → 从剪贴板导入
  4. 启用配置

V2RayN/V2RayNG:
  1. 复制Vmess链接
  2. 在客户端中导入
  3. 启用配置

================================================
服务管理命令
================================================

Shadowsocks:
  启动: systemctl start shadowsocks-libev
  停止: systemctl stop shadowsocks-libev
  重启: systemctl restart shadowsocks-libev
  状态: systemctl status shadowsocks-libev
  日志: journalctl -u shadowsocks-libev -f

V2Ray:
  启动: systemctl start v2ray
  停止: systemctl stop v2ray
  重启: systemctl restart v2ray
  状态: systemctl status v2ray
  日志: journalctl -u v2ray -f

Trojan:
  启动: systemctl start trojan
  停止: systemctl stop trojan
  重启: systemctl restart trojan
  状态: systemctl status trojan
  日志: journalctl -u trojan -f

================================================
安全建议
================================================

1. 定期更换密码
2. 限制连接IP (防火墙)
3. 启用日志监控
4. 配置fail2ban防止暴力破解
5. 限制单个IP的最大连接数
6. 定期更新系统和软件
7. 使用强加密方式
8. 考虑使用WebSocket+TLS混淆

================================================
性能优化
================================================

1. 启用BBR加速 (如已安装)
   查看: lsmod | grep bbr
   启用: echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
         echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
         sysctl -p

2. 优化内核参数 (已自动配置)

3. 使用CDN加速 (CloudFlare等)

================================================
================================================

本文件生成于: $(date)
配置文件位置: /opt/proxy-configs/

EOF

  # 生成Clash配置文件
  cat > /opt/proxy-configs/clash-config.yaml << EOF
# ========================================
# Clash 配置文件
# 美国节点
# ========================================

proxies:
  - name: "US-SS-1 | Shadowsocks"
    type: ss
    server: "$(curl -s ipv4.icanhazip.com)"
    port: ${SS_PORT:-8388}
    cipher: "aes-256-gcm"
    password: "${SS_PASSWORD:-password}"
    udp: true

  - name: "US-Vmess-1 | V2Ray"
    type: vmess
    server: "$(curl -s ipv4.icanhazip.com)"
    port: ${VMESS_PORT:-443}
    uuid: "${VMESS_UUID:-uuid}"
    alterId: 0
    cipher: "auto"
    network: "ws"
    tls: false
    ws-path: "/${VMESS_UUID}"

proxy-groups:
  - name: "自动选择"
    type: url-test
    proxies:
      - "US-SS-1 | Shadowsocks"
      - "US-Vmess-1 | V2Ray"
    url: "http://www.gstatic.com/generate_204"
    interval: 300
    tolerance: 150

  - name: "节点选择"
    type: select
    proxies:
      - "自动选择"
      - "US-SS-1 | Shadowsocks"
      - "US-Vmess-1 | V2Ray"

rules:
  - GEOIP,CN,DIRECT
  - MATCH,节点选择

# 基础设置
port: 7890
socks-port: 7891
allow-lan: false
mode: rule
log-level: info
EOF

  echo -e "${GREEN}✅ 配置汇总生成完成${NC}"
  echo "  📄 主配置文件: /opt/proxy-configs/README.txt"
  echo "  📄 Clash配置: /opt/proxy-configs/clash-config.yaml"
  echo "  📂 所有配置: /opt/proxy-configs/"
}

# 显示安装菜单
show_menu() {
  echo -e "${BLUE}╔════════════════════════════════════════════════╗${NC}"
  echo -e "${BLUE}║    美国节点安装菜单                            ║${NC}"
  echo -e "${BLUE}╚════════════════════════════════════════════════╝${NC}"
  echo ""
  echo -e "${CYAN}请选择要安装的代理协议:${NC}"
  echo ""
  echo "1) 安装 Shadowsocks (推荐，轻量快速)"
  echo "2) 安装 Vmess (V2Ray，功能强大)"
  echo "3) 安装 Trojan (TLS加密，难以识别)"
  echo "4) 安装 SSR (不推荐，兼容性差)"
  echo ""
  echo "a) 安装全部 (SS + Vmess + Trojan)"
  echo "o) 安装 BBR 加速"
  echo "t) 安装所有工具 (Docker, acme.sh)"
  echo ""
  echo "s) 生成配置汇总"
  echo "q) 退出"
  echo ""
  echo -e "${GREEN}输入选项 (1-4/a/o/t/s/q): ${NC}"
  read -r option
  
  case $option in
    1)
      install_shadowsocks
      ;;
    2)
      install_vmess
      ;;
    3)
      install_trojan
      ;;
    4)
      install_ssr
      ;;
    a|A)
      install_shadowsocks
      install_vmess
      install_trojan
      ;;
    o|O)
      install_bbr
      ;;
    t|T)
      install_tools
      ;;
    s|S)
      generate_summary
      ;;
    q|Q)
      echo -e "${GREEN}👋 退出安装${NC}"
      exit 0
      ;;
    *)
      echo -e "${RED}❌ 无效选项${NC}"
      ;;
  esac
  
  echo ""
  read -p "按回车键继续..."
  show_menu
}

# 主程序
main() {
  check_root
  check_os
  
  if [[ $# -eq 0 ]]; then
    update_system
    install_tools
    setup_firewall
    show_menu
  else
    case $1 in
      --ss|--shadowsocks)
        update_system
        install_tools
        setup_firewall
        install_shadowsocks
        generate_summary
        ;;
      --vmess|--v2ray)
        update_system
        install_tools
        setup_firewall
        install_vmess
        generate_summary
        ;;
      --trojan)
        update_system
        install_tools
        setup_firewall
        install_trojan
        generate_summary
        ;;
      --all)
        update_system
        install_tools
        setup_firewall
        install_shadowsocks
        install_vmess
        install_trojan
        install_bbr
        generate_summary
        ;;
      *)
        echo "用法: $0 [--ss|--vmess|--trojan|--all]"
        echo "或直接使用: $0 进入交互式菜单"
        exit 1
        ;;
    esac
  fi
}

# 执行主程序
main "$@"
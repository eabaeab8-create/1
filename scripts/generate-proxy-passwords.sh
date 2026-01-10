#!/bin/bash

# ============================================================================
# 代理配置密码生成器
# 用于生成高强度的Shadowsocks/VMess/Trojan密码
# 支持批量生成和导出到配置文件
# ============================================================================

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 加载BC库以支持高级数学运算
if command -v bc >/dev/null 2>&1; then
  BC_AVAILABLE=true
else
  BC_AVAILABLE=false
fi

# 配置目录
CONFIG_DIR="$(dirname "$0")/../proxy-configs"
OUTPUT_DIR="$CONFIG_DIR/generated"
 mkdir -p "$OUTPUT_DIR"

# 生成UUID
generate_uuid() {
  if command -v uuidgen &> /dev/null; then
    uuidgen
  else
    cat /proc/sys/kernel/random/uuid 2>/dev/null || python3 -c "import uuid; print(uuid.uuid4())" 2>/dev/null || python -c "import uuid; print(uuid.uuid4())"
  fi
}

# 生成强密码
generate_password() {
  openssl rand -base64 32 | tr -d '=+/'
}

# 生成VMess配置
generate_vmess_config() {
  local name=$1
  local server=$2
  local domain=$3
  
  local uuid=$(generate_uuid)
  local port=$((10000 + RANDOM % 50000))
  
  cat << EOF
{
  "v": "2",
  "ps": "$name",
  "add": "$server",
  "port": "$port",
  "id": "$uuid",
  "aid": "0",
  "scy": "auto",
  "net": "ws",
  "type": "none",
  "host": "$domain",
  "path": "/${name////}",
  "tls": "tls",
  "sni": "$domain",
  "alpn": ""
}
EOF
}

# 生成本地配置文件
generate_local_config() {
  echo -e "${BLUE}生成随机配置...${NC}"
  
  # 生成密码
  SS_PASSWORD=$(generate_password)
  TROJAN_PASSWORD=$(generate_password)
  SSR_PASSWORD=$(generate_password)
  VMESS_UUID=$(generate_uuid)
  
  # 生成配置文件
  cat > "$OUTPUT_DIR/generated-passwords.txt" << EOF
=====================================
代理配置文件 - 生成于 $(date)
=====================================

⚠️  重要提示：请立即修改这些配置！

【 Shadowsocks 】
密码: $SS_PASSWORD
加密方式: aes-256-gcm
端口: 8388

【 Trojan 】
密码: $TROJAN_PASSWORD
端口: 443

【 ShadowsocksR 】
密码: $SSR_PASSWORD
协议: auth_aes128_md5
混淆: tls1.2_ticket_auth
端口: 8388

【 Vmess 】
UUID: $VMESS_UUID
alterId: 0
端口: 443
传输: ws+tls

=====================================
服务器地址示例 (请替换为实际地址):
- us-node-1.example.com
- us-node-2.example.com
- us-vmess-1.example.com
- us-trojan-1.example.com
- us-ssr-1.example.com
=====================================
EOF

  # 生成Clash格式的配置
  cat > "$OUTPUT_DIR/clash-node-config.yaml" << EOF
# ========================================
# 美国节点配置 (Clash格式)
# 生成于 $(date)
# ========================================

# 代理节点
proxies:
  - name: "US-SS-1 | 高速节点"
    type: ss
    server: "us-node-1.your-domain.com"  # ⚠️ 替换为你的域名
    port: 8388
    cipher: "aes-256-gcm"
    password: "$SS_PASSWORD"
    udp: true
    plugin: "obfs"
    plugin-opts:
      mode: "tls"
      host: "cdn.your-domain.com"

  - name: "US-Vmess-1 | 稳定节点"
    type: vmess
    server: "us-vmess-1.your-domain.com"  # ⚠️ 替换为你的域名
    port: 443
    uuid: "$VMESS_UUID"
    alterId: 0
    cipher: "auto"
    network: "ws"
    tls: true
    servername: "us-vmess-1.your-domain.com"
    ws-path: "/vmess"
    ws-headers:
      Host: "us-vmess-1.your-domain.com"

  - name: "US-Trojan-1 | 安全节点"
    type: trojan
    server: "us-trojan-1.your-domain.com"  # ⚠️ 替换为你的域名
    port: 443
    password: "$TROJAN_PASSWORD"
    sni: "us-trojan-1.your-domain.com"
    skip-cert-verify: false
    udp: true

  - name: "US-SSR-1 | 兼容节点"
    type: ssr
    server: "us-ssr-1.your-domain.com"  # ⚠️ 替换为你的域名
    port: 8388
    cipher: "aes-256-cfb"
    password: "$SSR_PASSWORD"
    obfs: "tls1.2_ticket_auth"
    protocol: "auth_aes128_md5"
    obfs-param: "cdn.your-domain.com"
    protocol-param: ""

# 代理组
proxy-groups:
  - name: "自动选择"
    type: url-test
    proxies:
      - "US-SS-1 | 高速节点"
      - "US-Vmess-1 | 稳定节点"
      - "US-Trojan-1 | 安全节点"
    url: "http://www.gstatic.com/generate_204"
    interval: 300
    tolerance: 150

  - name: "节点选择"
    type: select
    proxies:
      - "自动选择"
      - "US-SS-1 | 高速节点"
      - "US-Vmess-1 | 稳定节点"
      - "US-Trojan-1 | 安全节点"
      - "US-SSR-1 | 兼容节点"

  - name: "负载均衡"
    type: load-balance
    proxies:
      - "US-SS-1 | 高速节点"
      - "US-Vmess-1 | 稳定节点"
    url: "http://www.gstatic.com/generate_204"
    interval: 300
    strategy: round-robin

  - name: "Netflix"
    type: select
    proxies:
      - "US-SS-1 | 高速节点"
      - "US-Vmess-1 | 稳定节点"
      - "US-Trojan-1 | 安全节点"
      - "US-SSR-1 | 兼容节点"

  - name: "YouTube"
    type: select
    proxies:
      - "自动选择"
      - "US-SS-1 | 高速节点"
      - "负载均衡"

  - name: "GLOBAL"
    type: select
    proxies:
      - "节点选择"
      - "自动选择"

# 规则
rules:
  - DOMAIN-SUFFIX,netflix.com,Netflix
  - DOMAIN-SUFFIX,youtube.com,YouTube
  - GEOIP,CN,DIRECT
  - MATCH,GLOBAL
EOF

  # 生成Shadowrocket格式的配置
  cat > "$OUTPUT_DIR/shadowrocket-us-config.conf" << EOF
# ========================================
# Shadowrocket 美国节点配置
# 生成于 $(date)
# ========================================

# Shadowsocks节点
ss://$(echo -n "aes-256-gcm:$SS_PASSWORD" | base64 | tr -d '\\n')@us-node-1.your-domain.com:8388?obfs=tls&obfs-host=cdn.your-domain.com#US-SS-1%20|%20%E9%AB%98%E9%80%9F%E8%8A%82%E7%82%B9

# Vmess节点 (WebSocket+TLS)
vmess://$(generate_vmess_config "US-Vmess-1" "us-vmess-1.your-domain.com" "us-vmess-1.your-domain.com" | base64 | tr -d '\\n')

# Trojan节点
trojan://$TROJAN_PASSWORD@us-trojan-1.your-domain.com:443?sni=us-trojan-1.your-domain.com&peer=us-trojan-1.your-domain.com#US-Trojan-1%20|%20%E5%AE%89%E5%85%A8%E8%8A%82%E7%82%B9

# SSR节点
ssr://$(echo -n "us-ssr-1.your-domain.com:8388:auth_aes128_md5:aes-256-cfb:tls1.2_ticket_auth:$SSR_PASSWORD" | base64 | tr -d '\\n')

[URL Rewrite]
^http://(www.)?gstatic.com/generate_204$ http://www.gstatic.com/generate_204 header

[Rule]
DOMAIN-SUFFIX,cn,DIRECT
GEOIP,CN,DIRECT
MATCH,PROXY

[MITM]
hostname = *.your-domain.com
EOF

  echo -e "${GREEN}✅ 配置生成成功！${NC}"
  echo ""
  echo -e "${YELLOW}生成的文件：${NC}"
  echo "  📄 $OUTPUT_DIR/generated-passwords.txt"
  echo "  📄 $OUTPUT_DIR/clash-node-config.yaml"
  echo "  📄 $OUTPUT_DIR/shadowrocket-us-config.conf"
  echo ""
  echo -e "${RED}⚠️  重要提示：${NC}"
  echo "  1. 立即修改配置文件中的域名"
  echo "  2. 将 your-domain.com 替换为实际域名"
  echo "  3. 配置SSL证书 (可选择Let's Encrypt免费证书)"
  echo ""
}

# 批量生成用户配置
generate_user_configs() {
  local user_count=${1:-5}
  
  echo -e "${BLUE}生成 $user_count 个用户配置...${NC}"
  mkdir -p "$OUTPUT_DIR/users"
  
  for i in $(seq 1 $user_count); do
    local username="user${i}"
    local password=$(generate_password)
    local uuid=$(generate_uuid)
    
    # 生成用户专属配置
    cat > "$OUTPUT_DIR/users/${username}-config.yaml" << EOF
# ========================================
# 用户: $username
# 生成于: $(date)
# ========================================

# 用户信息
username: $username

# Shadowsocks配置
ss:
  password: $password
  port: 8388
  method: aes-256-gcm

# Vmess配置
vmess:
  uuid: $uuid
  port: 443
  alterId: 0
  network: ws
  tls: true

# 连接信息
servers:
  - name: "US-Node-1"
    ss_url: "ss://$(echo -n "aes-256-gcm:$password" | base64 | tr -d '\\n')@us-node-1.example.com:8388"
    vmess_url: "vmess://$(generate_vmess_config "$username-vmess" "us-vmess-1.example.com" "us-vmess-1.example.com" | base64 | tr -d '\\n')"

# QR码数据 (扫码使用)
qr:
  ss: "ss://$(echo -n "aes-256-gcm:$password" | base64 | tr -d '\\n')@us-node-1.example.com:8388#${username}-ss"
  vmess: "vmess://$(generate_vmess_config "$username-vmess" "us-vmess-1.example.com" "us-vmess-1.example.com" | base64 | tr -d '\\n')#${username}-vmess"
EOF

    # 生成简洁版配置
    cat > "$OUTPUT_DIR/users/${username}-simple.txt" << EOF
=======================================
用户: $username
=======================================

SS密码: $password
Vmess UUID: $uuid

SS链接: ss://$(echo -n "aes-256-gcm:$password" | base64 | tr -d '\\n')@us-node-1.example.com:8388#$username

服务器: us-node-1.example.com
端口: 8388 (SS) / 443 (Vmess)

=======================================
EOF

  done
  
  echo -e "${GREEN}✅ 批量生成完成！${NC}"
  echo "  📁 $OUTPUT_DIR/users/"
}

# 显示使用帮助
show_help() {
  cat << EOF
${BLUE}╔════════════════════════════════════════════════╗${NC}
${BLUE}║    美国节点配置密码生成器                      ║${NC}
${BLUE}╚════════════════════════════════════════════════╝${NC}

${GREEN}使用方法:${NC}
  $0 [选项]

${YELLOW}选项:${NC}
  -h, --help          显示帮助信息
  -g, --generate      生成基础配置文件 (默认)  
  -u, --users <数量>  批量生成用户配置
  -c, --custom        交互式生成自定义配置

${YELLOW}示例:${NC}
  # 生成基础配置
  $0
  或
  $0 --generate

  # 生成10个用户配置
  $0 --users 10

  # 交互式生成
  $0 --custom

${BLUE}══════════════════════════════════════════════════${NC}

${GREEN}输出文件结构:${NC}
  proxy-configs/generated/
  ├── generated-passwords.txt          # 所有密码和配置
  ├── clash-node-config.yaml          # Clash配置
  ├── shadowrocket-us-config.conf    # Shadowrocket配置
  └── users/                          # 用户配置文件夹
      ├── user1-config.yaml
      ├── user1-simple.txt
      └── ...

${RED}重要提示:${NC}
  1. 生成的配置包含随机密码，请妥善保管
  2. 立即替换配置文件中的域名/IP地址
  3. 配置SSL/TLS证书 (建议使用Let's Encrypt)
  4. 定期更换密码以保证安全性

EOF
}

# 交互式生成配置
interactive_generate() {
  echo -e "${BLUE}═══════════════════════════════════════════════${NC}"
  echo -e "${BLUE}   交互式配置生成器${NC}"
  echo -e "${BLUE}═══════════════════════════════════════════════${NC}"
  
  read -p "请输入节点域名 (默认: us-node.example.com): " NODE_DOMAIN
  NODE_DOMAIN=${NODE_DOMAIN:-us-node.example.com}
  
  read -p "请输入CDN域名 (默认: cdn.example.com): " CDN_DOMAIN
  CDN_DOMAIN=${CDN_DOMAIN:-cdn.example.com}
  
  read -p "生成用户数量 (默认: 5): " USER_COUNT
  USER_COUNT=${USER_COUNT:-5}
  
  echo ""
  echo -e "${YELLOW}配置确认:${NC}"
  echo "  节点域名: $NODE_DOMAIN"
  echo "  CDN域名: $CDN_DOMAIN"
  echo "  用户数量: $USER_COUNT"
  echo ""
  
  read -p "确认生成? (y/n): " CONFIRM
  if [[ $CONFIRM =~ ^[Yy]$ ]]; then
    # 生成配置
    mkdir -p "$OUTPUT_DIR/users"
    
    for i in $(seq 1 $USER_COUNT); do
      username="user${i}"
      ss_password=$(generate_password)
      vmess_uuid=$(generate_uuid)
      trojan_password=$(generate_password)
      
      cat > "$OUTPUT_DIR/users/${username}-complete.conf" << EOF
# ========================================
# 用户: $username
# 节点域名: $NODE_DOMAIN
# 生成时间: $(date)
# =======================================

# Shadowsocks 配置
协议: Shadowsocks
服务器: $NODE_DOMAIN
端口: 8388
密码: $ss_password
加密方式: aes-256-gcm
插件: obfs (tls)
插件参数: host=$CDN_DOMAIN

SS链接: ss://$(echo -n "aes-256-gcm:$ss_password" | base64 | tr -d '\\n')@$NODE_DOMAIN:8388#$username-ss

# Vmess 配置
协议: Vmess
服务器: vmess.$NODE_DOMAIN
端口: 443
UUID: $vmess_uuid
alterId: 0
传输方式: WebSocket (ws)
路径: /${NODE_DOMAIN////}
TLS: 启用
SNI: vmess.$NODE_DOMAIN

Vmess链接: vmess://$(generate_vmess_config "$username" "vmess.$NODE_DOMAIN" "vmess.$NODE_DOMAIN" | base64 | tr -d '\\n')#$username-vmess

# Trojan 配置
协议: Trojan  
服务器: trojan.$NODE_DOMAIN
端口: 443
密码: $trojan_password
SNI: trojan.$NODE_DOMAIN

Trojan链接: trojan://$trojan_password@trojan.$NODE_DOMAIN:443?sni=trojan.$NODE_DOMAIN&peer=trojan.$NODE_DOMAIN#$username-trojan

# ========================================
# QR码生成 (扫码使用)
# ========================================
SS二维码数据: $(echo -n "aes-256-gcm:$ss_password" | base64 | tr -d '\\n')@$NODE_DOMAIN:8388#$username
Vmess二维码数据: $(generate_vmess_config "$username" "vmess.$NODE_DOMAIN" "vmess.$NODE_DOMAIN" | base64 | tr -d '\\n')#$username

# ========================================
# 使用说明
# ========================================
# Shadowrocket: 点击配置 → 添加 → 从剪贴板导入
# Clash: 将配置文件导入到客户端
# V2RayN: 订阅/手动添加服务器
# ========================================
EOF

    done
    
    echo -e "${GREEN}✅ 交互式配置生成完成！${NC}"
    echo "  📁 配置目录: $OUTPUT_DIR/users/"
    
  else
    echo -e "${YELLOW}已取消操作${NC}"
    exit 0
  fi
}

# 主逻辑
main() {
  case "${1:---generate}" in
    -h|--help)
      show_help
      ;;
    -g|--generate)
      generate_local_config
      ;;
    -u|--users)
      generate_user_configs "${2:-5}"
      ;;
    --custom)
      interactive_generate
      ;;
    *)
      if [[ -n "$1" ]] && [[ "$1" =~ ^[0-9]+$ ]]; then
        generate_user_configs "$1"
      else
        show_help
        exit 1
      fi
      ;;
  esac
}

# 执行主程序
main "$@"

# 设置脚本权限
chmod +x "$(dirname "$0")/generate-proxy-passwords.sh"
# 美国节点配置方案 🇺🇸

> 中国大陆IP切换使用的稳定高速节点 | 复制粘贴即用 | 支持Clash和Shadowrocket

## 🚀 快速开始

###1️⃣ Shadowrocket (iOS) 配置

```bash
# 方式1: 直接导入配置文件
cp proxy-configs/shadowrocket-us-proxy.conf ~/Downloads/

# 方式2: 复制配置内容
1. 打开 Shadowrocket 应用
2. 点击右上角 "+" 号
3. 选择 "从剪贴板导入"
4. 复制下方配置内容并导入
```

### 2️⃣ Clash (多平台) 配置

```bash
# 复制配置文件
cp proxy-configs/clash-us-proxy.yaml ~/Downloads/

# 在Clash中添加配置:
# Windows/Mac: 配置 → 导入 → 选择文件
# Linux: 将文件放入 ~/.config/clash/config.yaml
```

---

## 📋 配置文件说明

### Shadowrocket 配置结构

```conf
# Shadowsocks 节点 (推荐)
ss://加密方式:密码@服务器:端口?参数#备注

# Vmess 节点
vmess://BASE64编码的JSON配置

# Trojan 节点
trojan://密码@服务器:端口?参数#备注

# SSR 节点
ssr://BASE64编码的完整配置
```

### Clash 配置结构

```yaml
proxies:
  - name: "显示名称"
    type: ss/vmess/trojan/ssr
    server: "服务器地址"
    port: 端口
    # ... 协议特定参数

proxy-groups:
  - name: "节点选择"
    type: select/url-test/load-balance
    proxies: [节点列表]
```

---

## 🔧 节点配置详解

### 1. Shadowsocks (SS) 节点配置

#### 基础配置
```yaml
# Clash格式
- name: "US-SS-1"
  type: ss
  server: "us-node.example.com"
  port: 8388
  cipher: "aes-256-gcm"
  password: "your-password"
  udp: true

# Shadowrocket格式
ss://aes-256-gcm:your-password@us-node.example.com:8388#US-SS-1
```

#### 高级配置 (混淆插件)
```yaml
# 带Obfs混淆
plugin: "obfs"
plugin-opts:
  mode: "tls"
  host: "cdn.example.com"

# 带V2Ray插件
plugin: "v2ray-plugin"
plugin-opts:
  mode: "websocket"
  tls: true
  host: "cdn.example.com"
  path: "/ws"
```

**支持的加密方式:**
- `aes-256-gcm` (推荐)
- `aes-128-gcm` (速度快)
- `chacha20-poly1305` (移动设备友好)
- `aes-256-cfb` (兼容性佳)

---

### 2. Vmess 节点配置

#### WebSocket + TLS 配置 (推荐)
```yaml
- name: "US-Vmess-1"
  type: vmess
  server: "us-vmess.example.com"
  port: 443
  uuid: "your-uuid-here"
  alterId: 0
  cipher: "auto"
  network: "ws"
  tls: true
  servername: "us-vmess.example.com"
  ws-path: "/vmess"
  ws-headers:
    Host: "us-vmess.example.com"
```

**配置说明:**
- `uuid`: 使用 `uuidgen` 或在线工具生成
- `alterId`: 建议设置为 0 (VMess AEAD)
- `network`: ws (WebSocket) / tcp
- `tls`: true (必须配置SSL证书)
- `ws-path`: WebSocket路径

---

### 3. Trojan 节点配置

```yaml
- name: "US-Trojan-1"
  type: trojan
  server: "us-trojan.example.com"
  port: 443
  password: "your-trojan-password"
  sni: "us-trojan.example.com"    # 域名
  skip-cert-verify: false          # 建议false
  udp: true
```

**特点:**
- ✅ TLS加密，伪装成HTTPS流量
- ✅ 较难被识别和封锁
- ✅ 性能优秀
- ✅ 需要域名和SSL证书

---

### 4. ShadowsocksR (SSR) 节点配置

```yaml
- name: "US-SSR-1"
  type: ssr
  server: "us-ssr.example.com"
  port: 8388
  cipher: "aes-256-cfb"
  password: "your-ssr-password"
  obfs: "tls1.2_ticket_auth"
  protocol: "auth_aes128_md5"
  obfs-param: "cdn.example.com"
  protocol-param: "your-protocol-param"
```

**支持的混淆 (obfs):**
- `tls1.2_ticket_auth` (推荐)
- `http_simple`
- `http_post`
- `plain`

**支持的协议 (protocol):**
- `auth_aes128_md5` (推荐)
- `auth_aes128_sha1`
- `auth_chain_a`

---

## 🎯 最佳实践

### 1. 负载均衡配置

```yaml
proxy-groups:
  - name: "负载均衡"
    type: load-balance
    proxies:
      - "US-SS-1"
      - "US-SS-2"
      - "US-Vmess-1"
    url: "http://www.gstatic.com/generate_204"
    interval: 300
    strategy: round-robin
```

**策略选项:**
- `round-robin`: 轮询分配
- `random`: 随机选择

---

### 2. 自动选择最快节点

```yaml
proxy-groups:
  - name: "自动选择"
    type: url-test
    proxies: [节点列表]
    url: "http://www.gstatic.com/generate_204"
    interval: 300      # 测试间隔(秒)
    tolerance: 150     # 延迟容差(ms)
```

---

### 3. Netflix/流媒体解锁

```yaml
proxy-groups:
  - name: "Netflix"
    type: select
    proxies:
      - "US-Vmess-1"   # 支持解锁的节点
      - "US-Trojan-1"

rules:
  - DOMAIN-SUFFIX,netflix.com,Netflix
  - DOMAIN-SUFFIX,netflix.net,Netflix
```

---

## 🌏 路由规则配置

### 智能路由分流

```yaml
rules:
  # 中国域名直连
  - DOMAIN-SUFFIX,cn,DIRECT
  - GEOIP,CN,DIRECT
  
  # 国际服务代理
  - DOMAIN-SUFFIX,google.com,GLOBAL
  - DOMAIN-SUFFIX,github.com,GLOBAL
  - DOMAIN-SUFFIX,youtube.com,GLOBAL
  
  # 流媒体
  - DOMAIN-SUFFIX,netflix.com,Netflix
  - DOMAIN-SUFFIX,disney.com,Netflix
  
  # 社交应用
  - DOMAIN-SUFFIX,facebook.com,GLOBAL
  - DOMAIN-SUFFIX,instagram.com,GLOBAL
  
  # Telegram
  - DOMAIN-SUFFIX,telegram.org,Telegram
  - IP-CIDR,91.108.0.0/16,Telegram
  - IP-CIDR,149.154.0.0/16,Telegram
  
  # 其余全部代理
  - MATCH,GLOBAL
```

**规则优先级:** 从上到下，先匹配先执行

---

## 🔒 安全建议

### 1. 密码安全
```bash
# 生成高强度密码
openssl rand -base64 32

# 生成UUID
uuidgen
```

### 2. TLS/SSL配置
- 使用有效的SSL证书 (Let's Encrypt免费)
- 配置正确的 `sni` 和 `servername`
- `skip-cert-verify: false` (不推荐跳过验证)

### 3. 混淆配置
- 使用 `tls` 混淆伪装HTTPS
- 设置合理的 `host` (cdn域名)
- WebSocket路径建议自定义

---

## 📊 性能优化

### 1. 节点选择建议

| 场景 | 推荐协议 | 原因 |
|------|---------|------|
| 日常浏览 | SS+Obfs | 速度快，延迟低 |
| 流媒体 | Vmess/Trojan | 稳定，抗干扰 |
| 下载 | SS/SSR | 带宽大 |
| 游戏 | SS+UDP | 支持UDP转发 |

### 2. DNS优化

```yaml
dns:
  enable: true
  ipv6: false
  default-nameserver:
    - 223.5.5.5      # 阿里DNS
    - 119.29.29.29   # 腾讯DNS
  nameserver:
    - https://doh.pub/dns-query
    - https://dns.alidns.com/dns-query
  fallback:
    - https://1.1.1.1/dns-query    # Cloudflare
    - https://dns.google/dns-query  # Google DNS
```

### 3. UDP转发

```yaml
# 游戏、视频通话需要开启
- name: "US-SS-1"
  udp: true    # 启用UDP转发
```

---

## 🛠️ 故障排除

### 1. 节点连接失败

```bash
# 检查服务器连通性
ping server.example.com
telnet server.example.com 8388

# 检查端口是否开放
nc -vz server.example.com 8388

# 查看日志
# Clash: 日志页面
# Shadowrocket: 设置 → 诊断
```

### 2. 速度慢/延迟高

- 切换节点协议 (SS → Vmess)
- 更换混淆方式 (plain → tls)
- 检查服务器负载
- 选择地理位置更近的节点

### 3. Netflix等流媒体无法观看

- 检查节点是否支持流媒体解锁
- 更换支持解锁的节点
- 清除DNS缓存
- 尝试不同的协议 (Trojan效果更好)

---

## 🔧 工具推荐

### 配置文件生成
- [ACL4SSR规则订阅](https://github.com/ACL4SSR/ACL4SSR)
- [Loyalsoldier规则集](https://github.com/Loyalsoldier/clash-rules)
- [自动生成工具](https://subconverter-web.now.sh)

### 节点管理
- **Clash**: Clash for Windows, ClashX, Clash for Android
- **Shadowrocket**: iOS专用 (付费)
- **Quantumult X**: iOS高级代理工具 (付费)

---

## 📄 完整配置示例

### Shadowrocket完整配置

```conf
# 配置说明: 美国节点 + 智能分流
[General]
dns-server = system, 223.5.5.5, 119.29.29.29
ipv6 = false

[Proxy]
ss://aes-256-gcm:your-password@us-node-1.example.com:8388#US-SS-1
vmess://YOUR_VMESS_CONFIG_HERE#US-Vmess-1
trojan://your-trojan-password@us-trojan-1.example.com:443#US-Trojan-1

[Proxy Group]
自动选择 = url-test, US-SS-1, US-Vmess-1, US-Trojan-1, url=http://www.gstatic.com/generate_204, interval=300
节点选择 = select, 自动选择, US-SS-1, US-Vmess-1, US-Trojan-1
Netflix = select, US-Vmess-1, US-Trojan-1
YouTube = select, 自动选择, US-SS-1

[Rule]
DOMAIN-SUFFIX,cn,DIRECT
GEOIP,CN,DIRECT
DOMAIN-SUFFIX,netflix.com,Netflix
DOMAIN-SUFFIX,youtube.com,YouTube
MATCH,节点选择
```

### Clash完整配置

见 `proxy-configs/clash-us-proxy.yaml`

---

## ⚠️ 注意事项

1. **合法性**: 请遵守当地法律法规
2. **安全性**: 定期更换密码，使用强加密
3. **稳定性**: 多节点备份，自动切换
4. **更新维护**: 定期更新规则和客户端
5. **流量控制**: 注意服务器流量限制
6. **隐私保护**: 选择可信的服务提供商

---

## 📚 相关资源

- [Shadowsocks-libev](https://github.com/shadowsocks/shadowsocks-libev)
- [V2Ray-core](https://github.com/v2fly/v2ray-core)
- [Trojan-gfw](https://github.com/trojan-gfw/trojan)
- [Clash](https://github.com/Dreamacro/clash)
- [ACL4SSR](https://github.com/ACL4SSR/ACL4SSR)

---

## 💡 快速部署命令

```bash
# 1. 安装代理软件 (以Shadowsocks为例)
# Ubuntu/Debian
apt-get update && apt-get install -y shadowsocks-libev

# CentOS/RHEL
yum install -y epel-release && yum install -y shadowsocks-libev

# 2. 生成配置文件
cat > /etc/shadowsocks-libev/config.json <<EOF
{
    "server":"0.0.0.0",
    "server_port":8388,
    "password":"$(openssl rand -base64 32)",
    "timeout":300,
    "method":"aes-256-gcm",
    "fast_open": true
}
EOF

# 3. 启动服务
systemctl enable shadowsocks-libev
systemctl start shadowsocks-libev

# 4. 查看日志
journalctl -u shadowsocks-libev -f
```

---

**最后更新**: 2024年
**支持协议**: Shadowsocks, Vmess, Trojan, SSR
**适用平台**: iOS, Android, Windows, macOS, Linux
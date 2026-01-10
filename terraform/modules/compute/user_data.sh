#!/bin/bash
set -e

# Update system
yum update -y

# Install dependencies
yum install -y httpd php php-mysqlnd

# Install Xray
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

# Configure Xray (VLESS + WebSocket)
cat > /usr/local/etc/xray/config.json <<'EOF'
{
    "inbounds": [
        {
            "port": 8080,
            "protocol": "vless",
            "settings": {
                "clients": [
                    {
                        "id": "e72252a1-122e-436e-984e-09a259c771c5",
                        "level": 0
                    }
                ],
                "decryption": "none"
            },
            "streamSettings": {
                "network": "ws",
                "wsSettings": {
                    "path": "/ray"
                }
            }
        }
    ],
    "outbounds": [
        {
            "protocol": "freedom"
        }
    ]
}
EOF

# Configure Apache to proxy WebSocket
cat > /etc/httpd/conf.d/proxy-xray.conf <<'EOF'
ProxyPass "/ray" "ws://localhost:8080/ray"
ProxyPassReverse "/ray" "ws://localhost:8080/ray"
EOF

# Configure application
cat > /var/www/html/index.php <<'EOF'
<?php
$region = getenv('AWS_REGION') ?: getenv('REGION') ?: 'unknown';
$env = getenv('ENVIRONMENT') ?: 'unknown';
echo "<h1>Global Nodes Infrastructure</h1>";
echo "<p>Region: " . htmlspecialchars($region) . "</p>";
echo "<p>Environment: " . htmlspecialchars($env) . "</p>";
echo "<p>Hostname: " . gethostname() . "</p>";
echo "<p>Timestamp: " . date('Y-m-d H:i:s') . "</p>";
?>
EOF

# Health check endpoint
cat > /var/www/html/health <<'EOF'
OK
EOF

# Start Apache and Xray
systemctl enable httpd
systemctl start httpd
systemctl enable xray
systemctl start xray

# Log user data completion
echo "User data script completed at $(date)" >> /var/log/user-data.log

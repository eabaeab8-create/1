#!/bin/bash
set -e

# Update system
yum update -y

# Install dependencies
yum install -y httpd php php-mysqlnd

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

# Start Apache
systemctl enable httpd
systemctl start httpd

# Log user data completion
echo "User data script completed at $(date)" >> /var/log/user-data.log

#!/bin/bash

# Backup Script for Global Nodes Infrastructure
# This script creates backups of critical infrastructure configurations

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Configuration
BACKUP_DIR="./backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
ENVIRONMENT=${1:-dev}

print_info "Starting backup for environment: $ENVIRONMENT"

# Create backup directory
mkdir -p "$BACKUP_DIR"

# Backup Terraform state
print_info "Backing up Terraform state..."
TERRAFORM_DIR="./terraform/environments/${ENVIRONMENT}"
if [ -d "$TERRAFORM_DIR" ]; then
    cd "$TERRAFORM_DIR"
    terraform init -backend=false > /dev/null 2>&1
    terraform output -json > "$BACKUP_DIR/outputs_${ENVIRONMENT}_${TIMESTAMP}.json"
    print_success "Terraform outputs backed up"
    cd - > /dev/null
fi

# Backup VPC configurations
print_info "Backing up VPC configurations..."
aws ec2 describe-vpcs \
    --filters "Name=tag:Environment,Values=${ENVIRONMENT}" \
    --query "Vpcs[*].{VpcId:VpcId,Cidr:CidrBlock,Tags:Tags}" \
    --output json > "$BACKUP_DIR/vpcs_${ENVIRONMENT}_${TIMESTAMP}.json"
print_success "VPC configurations backed up"

# Backup Auto Scaling Groups
print_info "Backing up Auto Scaling Groups..."
aws autoscaling describe-auto-scaling-groups \
    --query "AutoScalingGroups[?contains(Tags[?Key==\`Environment\`].Value, \`${ENVIRONMENT}\`)].{Name:AutoScalingGroupName,MinSize:MinSize,MaxSize:MaxSize,DesiredCapacity:DesiredCapacity}" \
    --output json > "$BACKUP_DIR/asg_${ENVIRONMENT}_${TIMESTAMP}.json"
print_success "Auto Scaling Groups backed up"

# Backup Load Balancers
print_info "Backing up Load Balancers..."
aws elbv2 describe-load-balancers \
    --query "LoadBalancers[?contains(Tags[?Key==\`Environment\`].Value, \`${ENVIRONMENT}\`)].{DNS:DNSName,ARN:LoadBalancerArn,Type:Type,Scheme:Scheme}" \
    --output json > "$BACKUP_DIR/lbs_${ENVIRONMENT}_${TIMESTAMP}.json"
print_success "Load Balancers backed up"

# Backup Route53 records
print_info "Backing up Route53 records..."
ZONE_ID=$(aws route53 list-hosted-zones \
    --query "HostedZones[?Name==\`${ENVIRONMENT}.global-nodes.example.com.\`].Id" \
    --output text 2>/dev/null || echo "")

if [ -n "$ZONE_ID" ]; then
    aws route53 list-resource-record-sets \
        --hosted-zone-id "$ZONE_ID" \
        --output json > "$BACKUP_DIR/route53_${ENVIRONMENT}_${TIMESTAMP}.json"
    print_success "Route53 records backed up"
else
    print_info "No Route53 zone found for this environment"
fi

# Backup CloudWatch Alarms
print_info "Backing up CloudWatch Alarms..."
aws cloudwatch describe-alarms \
    --alarm-name-prefix "${ENVIRONMENT}" \
    --output json > "$BACKUP_DIR/alarms_${ENVIRONMENT}_${TIMESTAMP}.json"
print_success "CloudWatch Alarms backed up"

# Create summary
print_info "Creating backup summary..."
cat > "$BACKUP_DIR/summary_${ENVIRONMENT}_${TIMESTAMP}.txt" << EOF
Infrastructure Backup Summary
=============================
Environment: ${ENVIRONMENT}
Timestamp: ${TIMESTAMP}
Files:
- outputs_${ENVIRONMENT}_${TIMESTAMP}.json
- vpcs_${ENVIRONMENT}_${TIMESTAMP}.json
- asg_${ENVIRONMENT}_${TIMESTAMP}.json
- lbs_${ENVIRONMENT}_${TIMESTAMP}.json
- route53_${ENVIRONMENT}_${TIMESTAMP}.json (if applicable)
- alarms_${ENVIRONMENT}_${TIMESTAMP}.json
EOF

# Cleanup old backups (keep last 7 days)
print_info "Cleaning up old backups (older than 7 days)..."
find "$BACKUP_DIR" -name "*_${ENVIRONMENT}_*.json" -mtime +7 -delete
find "$BACKUP_DIR" -name "*_${ENVIRONMENT}_*.txt" -mtime +7 -delete

print_success "Backup completed successfully!"
print_info "Backup location: $BACKUP_DIR"

# Global Nodes Infrastructure - Configuration Guide

## Overview

This infrastructure setup provides a multi-region deployment across US and Europe, implementing global load balancing, CDN, monitoring, and disaster recovery capabilities.

## Architecture

### Regions

- **US Primary Region**: `us-east-1` (Virginia)
- **Europe Region**: `eu-central-1` (Frankfurt)

### Components

#### Network Infrastructure

- **VPCs**: Separate VPCs for each region with non-overlapping CIDR blocks
  - US: `10.0.0.0/16` (dev) / `10.10.0.0/16` (prod)
  - Europe: `10.1.0.0/16` (dev) / `10.11.0.0/16` (prod)

- **Subnets**: Public and private subnets across multiple availability zones
  - 2 AZs in dev, 3 AZs in prod
  - NAT Gateways for outbound internet access from private subnets

- **VPC Peering**: Cross-region connectivity between US and Europe VPCs
- **VPN Gateway**: Optional for connecting to on-premises or other networks

#### Compute Infrastructure

- **Auto Scaling Groups**: Automatically scale based on demand
  - Min instances: 2 (dev) / 3 (prod)
  - Max instances: 6 (dev) / 10 (prod)
  - Default capacity: 2 (dev) / 4 (US prod), 3 (Europe prod)

- **Instance Types**:
  - Dev: `t3.medium` (2 vCPU, 4 GB RAM)
  - Prod: `t3.large` (2 vCPU, 8 GB RAM)

- **Launch Template**: Configured with:
  - Latest Amazon Linux 2 AMI
  - Security groups for HTTP/HTTPS
  - IAM instance profile for CloudWatch, SSM, and X-Ray access
  - User data script for automatic configuration

#### Load Balancing

- **Application Load Balancers**: One in each region
  - Public-facing with HTTP to HTTPS redirect
  - Health checks on `/health` endpoint
  - SSL/TLS termination

- **Global Routing**:
  - Latency-based routing via Route53
  - Automatic failover to nearest region
  - Region-specific endpoints (us.domain.com, europe.domain.com)

#### CDN (CloudFront)

- **Global Edge Network**: Distribute content closer to users
- **Origin Failover**: Route to backup origin if primary fails
- **Caching Policies**: Optimized cache settings for performance
- **Custom Domains**: Support for multiple domain aliases

#### DNS (Route53)

- **Hosted Zone**: Managed zone for your domain
- **Record Types**:
  - A records for load balancers
  - CNAME records for CDN
  - Latency-based routing records for API endpoints
- **Health Checks**: Monitor endpoint availability and route traffic away from unhealthy endpoints

#### Monitoring & Logging

- **CloudWatch**:
  - Metrics collection for all resources
  - Custom dashboards for monitoring
  - Alarms for CPU, memory, response times, errors

- **Logging**:
  - VPC Flow Logs for network traffic
  - Application logs sent to CloudWatch Logs
  - Log retention: 7-14 days

- **Alerts**:
  - SNS notifications for critical alerts
  - Email integration for on-call teams

#### Security

- **IAM Roles**: Least-privilege access for EC2 instances
- **Security Groups**: Restrictive rules for traffic flow
- **KMS Encryption**: Encryption for logs and secrets
- **SSM**: Secure access management for instances

## Prerequisites

### AWS Account Setup

1. **AWS Account**: Active AWS account with appropriate permissions
2. **IAM User**: Create an IAM user with the following permissions:
   - AdministratorAccess (or least-privilege equivalent)
   - Programmatic access enabled

3. **AWS CLI**: Install and configure AWS CLI
   ```bash
   pip install awscli
   aws configure
   ```

4. **Terraform**: Install Terraform 1.5.0 or higher
   ```bash
   # Linux/Mac
   wget https://releases.hashicorp.com/terraform/1.5.0/terraform_1.5.0_linux_amd64.zip
   unzip terraform_1.5.0_linux_amd64.zip
   sudo mv terraform /usr/local/bin/

   # Mac
   brew install terraform
   ```

### Domain Setup

1. **Domain Name**: Registered domain (e.g., `yourdomain.com`)
2. **Route53 Hosted Zone**: Create a hosted zone in Route53
   - Copy the NS records to your domain registrar

3. **SSL Certificate**: Request ACM certificate in `us-east-1`
   - Must be in us-east-1 for CloudFront
   - Validate via DNS or email

### Backend Configuration

Before deploying, configure the Terraform backend:

1. Create an S3 bucket for state:
   ```bash
   aws s3api create-bucket \
       --bucket global-infrastructure-tfstate \
       --region us-east-1 \
       --create-bucket-configuration LocationConstraint=us-east-1

   aws s3api put-bucket-versioning \
       --bucket global-infrastructure-tfstate \
       --versioning-configuration Status=Enabled

   aws s3api put-bucket-encryption \
       --bucket global-infrastructure-tfstate \
       --server-side-encryption-configuration '{
         "Rules": [{"ApplyServerSideEncryptionByDefault": {"SSEAlgorithm": "AES256"}}]
       }'
   ```

2. Create DynamoDB table for state locking:
   ```bash
   aws dynamodb create-table \
       --table-name global-infrastructure-locks \
       --attribute-definitions AttributeName=LockID,AttributeType=S \
       --key-schema AttributeName=LockID,KeyType=HASH \
       --billing-mode PAY_PER_REQUEST \
       --region us-east-1
   ```

## Configuration

### Environment Variables

Create a `terraform.tfvars` file in your environment directory:

```hcl
# Development Environment
project_name              = "global-nodes-infrastructure"
environment               = "dev"

# Regions
primary_region            = "us-east-1"
europe_region             = "eu-central-1"

# Domain Configuration
domain_name               = "yourdomain.com"
create_route53_zone       = true
certificate_arn           = "arn:aws:acm:us-east-1:123456789012:certificate/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# Scaling
instance_type             = "t3.medium"
min_instance_count        = 2
max_instance_count        = 6
desired_capacity_us       = 2
desired_capacity_europe   = 2

# Optional
key_name                  = "your-ssh-key"
enable_monitoring         = true
enable_cdn                = true
aliases                   = ["www.yourdomain.com", "app.yourdomain.com"]
alarm_email_endpoints     = ["admin@yourdomain.com"]
```

### Production Configuration

For production, override these values:

```hcl
environment               = "prod"
instance_type             = "t3.large"
min_instance_count        = 3
max_instance_count        = 10
desired_capacity_us       = 4
desired_capacity_europe   = 3
availability_zones_us      = ["us-east-1a", "us-east-1b", "us-east-1c"]
availability_zones_europe = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
```

## Deployment

### Initial Deployment

1. **Clone the repository** and navigate to the project directory

2. **Configure variables**:
   ```bash
   cd terraform/environments/dev
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

3. **Initialize Terraform**:
   ```bash
   terraform init -upgrade
   ```

4. **Review the plan**:
   ```bash
   terraform plan -out=tfplan
   ```

5. **Apply the changes**:
   ```bash
   terraform apply tfplan
   ```

### Using Deployment Scripts

Alternatively, use the provided scripts:

```bash
# Deploy development environment
./scripts/deploy.sh dev

# Deploy production environment
./scripts/deploy.sh prod
```

### Verification

After deployment, verify the following:

1. **Load Balancers**:
   ```bash
   # US
   curl http://<US_LB_DNS>
   # Europe
   curl http://<EUROPE_LB_DNS>
   ```

2. **DNS Records**:
   ```bash
   dig us.yourdomain.com
   dig europe.yourdomain.com
   dig yourdomain.com
   ```

3. **CloudWatch Dashboard**:
   - Navigate to CloudWatch → Dashboards
   - View the dashboard for your environment

## Operations

### Scaling

#### Manual Scaling

```bash
# Scale US region
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <US_ASG_NAME> \
    --desired-capacity 4

# Scale Europe region
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <EUROPE_ASG_NAME> \
    --desired-capacity 3
```

#### Scheduled Scaling

Auto Scaling Groups are configured with:
- Scale up at 6:00 AM UTC on weekdays
- Scale down at 10:00 PM UTC on weekdays

Modify `terraform/modules/compute/main.tf` to adjust schedules.

### Monitoring

#### CloudWatch Alarms

Alarms are configured for:
- CPU utilization > 75%
- Memory utilization > 80%
- Unhealthy hosts detected
- 5XX error rate threshold
- Response time > 5 seconds

#### Dashboard Access

View the dashboard in the AWS Console:
```
CloudWatch → Dashboards → global-nodes-infrastructure-dev
```

#### Log Collection

Application logs are automatically sent to CloudWatch Logs:
- `/aws/application/global-nodes-infrastructure/dev`
- `/aws/nginx/global-nodes-infrastructure/dev`
- `/aws/vpc/global-nodes-infrastructure/dev`

### Backup & Restore

#### Automated Backup

Run the backup script:

```bash
./scripts/backup.sh dev
```

This creates backups of:
- Terraform outputs
- VPC configurations
- Auto Scaling Groups
- Load Balancers
- Route53 records
- CloudWatch Alarms

#### Manual Backup

```bash
# Backup Terraform state
aws s3 sync s3://global-infrastructure-tfstate ./backups/tfstate

# Backup Route53
aws route53 list-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --output json > route53-backup.json
```

### Disaster Recovery

#### Region Failover

To failover traffic from one region to another:

```bash
# Update Route53 latency routing weight
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://failover.json
```

Example `failover.json`:
```json
{
  "Changes": [{
    "Action": "UPSERT",
    "ResourceRecordSet": {
      "Name": "api.yourdomain.com",
      "Type": "A",
      "SetIdentifier": "us-east-1",
      "Region": "us-east-1",
      "AliasTarget": {
        "HostedZoneId": "<US_LB_ZONE_ID>",
        "DNSName": "<US_LB_DNS>",
        "EvaluateTargetHealth": true
      },
      "LatencyRoutingPolicy": {
        "Region": "us-east-1"
      }
    }
  }]
}
```

### Maintenance

#### Rolling Updates

```bash
# Update launch template
terraform apply -target=module.compute_us.aws_launch_template.main

# Refresh instances
aws autoscaling start-instance-refresh \
    --auto-scaling-group-name <ASG_NAME> \
    --preferences '{"InstanceWarmup":300,"MinHealthyPercentage":80}'
```

#### Patch Management

Use AWS Systems Manager Patch Manager:

1. Navigate to Systems Manager → Patch Manager
2. Create a patch baseline
3. Create a maintenance window
4. Register instances to the window

## Troubleshooting

### Common Issues

#### Instance Not Joining ASG

1. Check security group rules
2. Verify IAM instance profile permissions
3. Review user data script in CloudWatch logs

#### DNS Not Propagating

1. Check Route53 health checks
2. Verify NS records at your domain registrar
3. Use `dig` to check DNS resolution

#### High Error Rates

1. Check CloudWatch metrics
2. Review application logs
3. Verify target health in load balancer
4. Check resource limits (CPU, memory)

#### CDN Not Serving Content

1. Verify origin accessibility
2. Check cache behavior settings
3. Invalidate CloudFront cache if needed:
   ```bash
   aws cloudfront create-invalidation \
       --distribution-id <DISTRIBUTION_ID> \
       --paths "/*"
   ```

## Cost Optimization

### Right-Sizing

Review instance utilization and adjust:

```bash
# Monitor CPU utilization over time
aws cloudwatch get-metric-statistics \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=AutoScalingGroupName,Value=<ASG_NAME> \
    --start-time 2024-01-01T00:00:00Z \
    --end-time 2024-01-31T23:59:59Z \
    --period 86400 \
    --statistics Average
```

### Savings

- **Reserved Instances**: For consistent workloads (10-36% savings)
- **Spot Instances**: For fault-tolerant workloads (up to 90% savings)
- **Savings Plans**: For predictable usage (up to 72% savings)

### Monitoring Costs

Enable cost monitoring:

```bash
aws ce enable-tracking
```

Set budgets in AWS Budgets:
- Monthly cost alert
- Forecasted cost alert
- Anomaly detection

## Security Best Practices

1. **Least Privilege**: Use IAM roles with minimal required permissions
2. **Encryption**: Enable encryption at rest and in transit
3. **Network Security**: Use security groups and NACLs to restrict access
4. **Patch Management**: Keep systems updated
5. **Audit Logging**: Enable CloudTrail for API audit trails
6. **Secrets Management**: Use AWS Secrets Manager or Parameter Store
7. **Multi-Factor Authentication**: Require MFA for all IAM users
8. **Vulnerability Scanning**: Use Amazon Inspector
9. **DDoS Protection**: Enable AWS Shield
10. **Compliance**: Review AWS Well-Architected Framework

## Support

For issues or questions:
1. Check CloudWatch logs and metrics
2. Review Terraform state files
3. Consult AWS documentation
4. Contact AWS Support (Business or Enterprise plans)

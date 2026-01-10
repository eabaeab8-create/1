# Global Nodes Infrastructure

> Multi-region cloud infrastructure deployment for US and Europe regions with global load balancing, CDN, monitoring, and disaster recovery capabilities.

## Overview

This project provides a comprehensive Infrastructure as Code (IaC) solution for deploying a global, highly available application infrastructure across AWS regions. It implements best practices for scalability, security, and operational excellence.

### Key Features

- **Multi-Region Deployment**: Active-active deployment across US (us-east-1) and Europe (eu-central-1)
- **Global Load Balancing**: Route53 latency-based routing for optimal performance
- **Content Delivery Network**: CloudFront CDN for low-latency content delivery
- **Auto Scaling**: Automatic scaling based on demand
- **High Availability**: Multi-AZ deployment with automatic failover
- **Comprehensive Monitoring**: CloudWatch metrics, logs, and alerts
- **Security Best Practices**: IAM roles, KMS encryption, security groups
- **Disaster Recovery**: Automated backups and failover procedures
- **Proxy Node Support**: Built-in VLESS+WebSocket proxy nodes for Shadowrocket and Clash with mainland China IP switching

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Global Users                             │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       │ Route53 (Latency-based)
                       ▼
            ┌──────────────────────┐
            │   CloudFront CDN     │
            └──────────┬───────────┘
                       │
              ┌────────┴────────┐
              ▼                 ▼
      ┌───────────────┐  ┌──────────────┐
      │  US Region    │  │ Europe Region│
      │  (us-east-1)  │  │(eu-central-1)│
      │               │  │              │
      │   ALB + ASG   │  │  ALB + ASG   │
      └───────┬───────┘  └──────┬───────┘
              │                 │
              └────────┬────────┘
                       │
              VPC Peering (encrypted)
```

## Project Structure

```
.
├── terraform/
│   ├── modules/              # Reusable Terraform modules
│   │   ├── vpc/            # VPC and networking
│   │   ├── compute/        # EC2 and Auto Scaling
│   │   ├── loadbalancer/   # Application Load Balancer
│   │   ├── cdn/            # CloudFront CDN
│   │   ├── monitoring/     # CloudWatch and logging
│   │   └── security/       # IAM, KMS, security
│   ├── environments/       # Environment-specific configs
│   │   ├── dev/           # Development environment
│   │   └── prod/          # Production environment
│   └── main.tf             # Root Terraform configuration
├── scripts/                # Deployment and management scripts
│   ├── deploy.sh          # Deploy infrastructure
│   ├── destroy.sh         # Destroy infrastructure
│   └── backup.sh          # Backup configurations
├── docs/                   # Documentation
│   ├── ARCHITECTURE.md    # Architecture documentation
│   ├── CONFIGURATION.md   # Configuration guide
│   └── OPERATIONS.md      # Operations guide
├── diagrams/              # Architecture diagrams
└── README.md             # This file
```

## Quick Start

### Prerequisites

- AWS account with appropriate permissions
- AWS CLI installed and configured
- Terraform 1.5.0 or higher
- Registered domain name (optional for production)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd global-nodes-infrastructure
   ```

2. **Configure AWS credentials**
   ```bash
   aws configure
   ```

3. **Set up backend** (for state management)
   ```bash
   # Create S3 bucket for Terraform state
   aws s3api create-bucket \
       --bucket global-infrastructure-tfstate \
       --region us-east-1

   # Create DynamoDB table for state locking
   aws dynamodb create-table \
       --table-name global-infrastructure-locks \
       --attribute-definitions AttributeName=LockID,AttributeType=S \
       --key-schema AttributeName=LockID,KeyType=HASH \
       --billing-mode PAY_PER_REQUEST \
       --region us-east-1
   ```

4. **Configure variables**
   ```bash
   cd terraform/environments/dev
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

5. **Deploy infrastructure**
   ```bash
   # Using the deployment script
   ../../scripts/deploy.sh dev

   # Or manually with Terraform
   terraform init
   terraform plan
   terraform apply
   ```

6. **Verify deployment**
   ```bash
   # Get load balancer DNS names
   terraform output us_lb_dns
   terraform output europe_lb_dns

   # Test connectivity
   curl http://<US_LB_DNS>
   curl http://<EUROPE_LB_DNS>
   ```

   ## Proxy Configuration

   This infrastructure automatically sets up VLESS+WebSocket proxy nodes on the EC2 instances. You can find ready-to-use configurations in the `configs/proxy` directory.

   ### Shadowrocket
   1. Open Shadowrocket.
   2. Go to `Settings` -> `Config`.
   3. Tap on `Add Config` and import `configs/proxy/shadowrocket.conf`.
   4. Or copy the VLESS links from `configs/proxy/proxy-links.txt`.

   ### Clash
   1. Use the `configs/proxy/clash-config.yaml` file.
   2. Replace `us.yourdomain.com` and `europe.yourdomain.com` with your actual domain names.
   3. Import the configuration into your Clash client.

   ### Mainland China IP Switching
   The provided configurations include GEOIP rules to ensure that traffic to mainland China IPs goes directly (DIRECT), while other traffic goes through the US or Europe nodes.

   ## Documentation

- **[Architecture](docs/ARCHITECTURE.md)**: Detailed architecture documentation including component descriptions, data flow, and design decisions
- **[Configuration](docs/CONFIGURATION.md)**: Complete configuration guide with prerequisites, variable definitions, and deployment procedures
- **[Operations](docs/OPERATIONS.md)**: Operations guide covering daily operations, incident response, maintenance, and troubleshooting

## Usage

### Deploy to Development

```bash
./scripts/deploy.sh dev
```

### Deploy to Production

```bash
./scripts/deploy.sh prod
```

### Destroy Infrastructure

```bash
# Destroy development environment
./scripts/destroy.sh dev

# Destroy production environment
./scripts/destroy.sh prod
```

### Backup Configuration

```bash
./scripts/backup.sh dev
```

## Configuration

### Environment Variables

Key configuration variables (see `terraform/environments/<env>/variables.tf`):

| Variable | Description | Default |
|----------|-------------|---------|
| `primary_region` | Primary AWS region (US) | `us-east-1` |
| `europe_region` | Europe AWS region | `eu-central-1` |
| `instance_type` | EC2 instance type | `t3.medium` (dev), `t3.large` (prod) |
| `min_instance_count` | Minimum instances per ASG | 2 (dev), 3 (prod) |
| `max_instance_count` | Maximum instances per ASG | 6 (dev), 10 (prod) |
| `domain_name` | Domain name for Route53 | Required |
| `enable_cdn` | Enable CloudFront CDN | `true` |
| `enable_monitoring` | Enable monitoring | `true` |

### Customizing Deployment

Create a `terraform.tfvars` file in your environment directory:

```hcl
project_name              = "my-global-app"
environment               = "dev"
domain_name               = "myapp.example.com"
certificate_arn           = "arn:aws:acm:us-east-1:123456789012:certificate/xxx"
instance_type             = "t3.medium"
min_instance_count        = 2
max_instance_count        = 6
desired_capacity_us       = 2
desired_capacity_europe   = 2
alarm_email_endpoints     = ["admin@example.com"]
```

## Monitoring

### CloudWatch Dashboard

After deployment, access the CloudWatch dashboard:
- **Dev**: `global-nodes-infrastructure-dev`
- **Prod**: `global-nodes-infrastructure-prod`

### Key Metrics

- **Request Count**: Total requests to load balancers
- **Error Rate**: 4XX and 5XX error rates
- **Response Time**: Latency metrics (p50, p90, p99)
- **CPU Utilization**: Instance CPU usage
- **Instance Count**: Number of instances in each ASG
- **Cache Hit Ratio**: CDN cache effectiveness

### Alarms

Critical alarms configured:
- CPU utilization > 75%
- Memory utilization > 80%
- Unhealthy hosts detected
- 5XX error rate threshold exceeded
- Response time > 5 seconds

Alarms send notifications via SNS to configured email endpoints.

## Scaling

### Auto Scaling

Infrastructure automatically scales based on:
- **CPU utilization**: Scale up when > 70%, scale down when < 30%
- **Scheduled scaling**: Scale up at 6:00 AM UTC, scale down at 10:00 PM UTC (weekdays)

### Manual Scaling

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

## Disaster Recovery

### Backup

Automated backups include:
- Terraform state and outputs
- VPC configurations
- Auto Scaling Group settings
- Route53 records
- CloudWatch alarms

Run backups manually:
```bash
./scripts/backup.sh dev
```

### Failover

Automatic failover via Route53:
- Health checks monitor load balancer endpoints
- Traffic routed away from unhealthy regions
- Latency-based routing to nearest healthy region

Manual failover:
```bash
# Update Route53 records to point to backup region
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://failover.json
```

## Security

### Best Practices Implemented

- ✅ IAM roles with least privilege
- ✅ KMS encryption for sensitive data
- ✅ Security groups with restrictive rules
- ✅ VPC Flow Logs for network monitoring
- ✅ SSL/TLS for all communications
- ✅ Regular security patching
- ✅ CloudTrail for audit logging

### Access Control

- No SSH access required (use AWS Systems Manager Session Manager)
- Multi-factor authentication for IAM users
- Resource-based policies for AWS services
- Network segmentation with public/private subnets

## Cost

### Estimated Costs

| Component | Dev (Monthly) | Prod (Monthly) |
|-----------|----------------|-----------------|
| EC2 Instances | ~$120 | ~$350 |
| Load Balancers | ~$40 | ~$40 |
| NAT Gateways | ~$80 | ~$80 |
| EBS Storage | ~$24 | ~$24 |
| CloudFront | Variable | Variable |
| CloudWatch | ~$50 | ~$100 |
| Route53 | $0.50 | $0.50 |
| **Total** | **~$314** | **~$594** |

*Note: Data transfer costs vary with actual usage*

### Cost Optimization

- Use Reserved Instances for predictable workloads (10-36% savings)
- Implement Savings Plans (up to 72% savings)
- Right-size instances based on utilization
- Optimize CloudFront cache hit ratio
- Set up cost alerts in AWS Budgets

## Troubleshooting

### Common Issues

**Instances not joining ASG**
- Check security group rules
- Verify IAM instance profile permissions
- Review user data script in CloudWatch logs

**DNS not propagating**
- Verify NS records at domain registrar
- Check Route53 health checks
- Use `dig` to test DNS resolution

**High error rates**
- Review CloudWatch metrics
- Check application logs
- Verify target health in load balancer

**CDN not serving content**
- Verify origin accessibility
- Check cache behavior settings
- Invalidate CloudFront cache if needed

For detailed troubleshooting, see [Operations Guide](docs/OPERATIONS.md).

## Support and Contributing

### Getting Help

- Review the [Architecture Documentation](docs/ARCHITECTURE.md)
- Check the [Configuration Guide](docs/CONFIGURATION.md)
- Consult the [Operations Guide](docs/OPERATIONS.md)
- Check CloudWatch logs and metrics
- Open an issue in the repository

### Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is proprietary software. All rights reserved.

## Authors

Infrastructure Team

## Acknowledgments

- AWS Well-Architected Framework
- Terraform AWS Module Registry
- Cloud Best Practices

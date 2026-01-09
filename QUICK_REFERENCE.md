# Quick Reference Guide

## Essential Commands

### Deployment
```bash
# Setup backend (one-time)
./scripts/setup-backend.sh

# Deploy to development
./scripts/deploy.sh dev

# Deploy to production
./scripts/depoy.sh prod
```

### Management
```bash
# Backup configuration
./scripts/backup.sh dev

# Destroy infrastructure (emergency)
./scripts/destroy.sh dev
```

### Terraform
```bash
# Navigate to environment
cd terraform/environments/dev

# Initialize
terraform init

# Plan changes
terraform plan -out=tfplan

# Apply changes
terraform apply tfplan

# View outputs
terraform output

# Destroy
terraform destroy
```

## Key Files

| Purpose | File |
|----------|-------|
| Project Overview | README.md |
| Architecture | docs/ARCHITECTURE.md |
| Configuration Guide | docs/CONFIGURATION.md |
| Operations Manual | docs/OPERATIONS.md |
| Deployment Guide | docs/DEPLOYMENT.md |
| Delivery Checklist | docs/DELIVERY_CHECKLIST.md |

## Architecture

```
Users → Route53 (latency-based) → CloudFront CDN
                                       ↓
                           ┌──────────┴──────────┐
                           ↓                     ↓
                     US Region            Europe Region
                  (us-east-1)          (eu-central-1)
                           ↓                     ↓
                      ALB + ASG             ALB + ASG
                           └──────────┬──────────┘
                                      ↓
                            VPC Peering (encrypted)
```

## Regions

| Region | Code | City | AZs |
|--------|-------|-------|------|
| US | us-east-1 | Virginia | 2 (dev) / 3 (prod) |
| Europe | eu-central-1 | Frankfurt | 2 (dev) / 3 (prod) |

## Endpoints

| Endpoint | Type | Target |
|----------|-------|---------|
| `us.yourdomain.com` | A record | US Load Balancer |
| `europe.yourdomain.com` | A record | Europe Load Balancer |
| `api.yourdomain.com` | Latency routing | Nearest region |
| `yourdomain.com` | CDN | CloudFront distribution |

## Monitoring

### CloudWatch Dashboard
- Dev: `global-nodes-infrastructure-dev`
- Prod: `global-nodes-infrastructure-prod`

### Key Metrics
- CPU Utilization (scale > 75%)
- Memory Utilization (alert > 80%)
- Request Count
- Error Rate (5XX)
- Response Time (alert > 5s)
- Cache Hit Ratio

### Alarms
All alarms send notifications via SNS to configured email addresses.

## Scaling

### Automatic Scaling
- CPU > 70% → Scale up (add 1 instance)
- CPU < 30% → Scale down (remove 1 instance)
- Schedule: Scale up at 6:00 AM UTC, scale down at 10:00 PM UTC (weekdays)

### Manual Scaling
```bash
# Scale US region
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <US_ASG_NAME> \
    --desired-capacity 4
```

## Backup

### Automated Backup
Run daily via cron:
```bash
0 2 * * 0 /path/to/scripts/backup.sh prod >> /var/log/backup.log 2>&1
```

### Manual Backup
```bash
./scripts/backup.sh dev
```

## Cost

| Environment | Monthly Cost |
|-------------|---------------|
| Dev | ~$314 |
| Prod | ~$594 |

### Cost Optimization
- Reserved Instances: 10-36% savings
- Savings Plans: Up to 72% savings
- Spot Instances: Up to 90% savings

## Troubleshooting

### Common Issues

**Instances not starting**
```bash
# Check ASG activity
aws autoscaling describe-scaling-activities \
    --auto-scaling-group-name <ASG_NAME>

# Check logs
aws logs tail /aws/application/global-nodes-infrastructure/dev --follow
```

**DNS not resolving**
```bash
# Check NS records
dig NS yourdomain.com

# Verify Route53
aws route53 list-resource-record-sets \
    --hosted-zone-id <ZONE_ID>
```

**High error rates**
```bash
# Check LB metrics
aws cloudwatch get-metric-statistics \
    --namespace AWS/ApplicationELB \
    --metric-name HTTPCode_Target_5XX_Count \
    --dimensions Name=LoadBalancer,Value=<LB_ARN>

# Check logs
aws logs filter-log-events \
    --log-group-name /aws/application/global-nodes-infrastructure/dev \
    --filter-pattern "ERROR"
```

## Security

### Access
- No SSH keys required (use AWS Systems Manager Session Manager)
- IAM roles with least privilege
- All traffic encrypted (SSL/TLS)

### Encryption
- EBS volumes: AWS-managed keys
- S3 buckets: AES-256
- CloudWatch Logs: KMS encryption
- VPC peering: AWS-managed encryption

## Emergency Procedures

### Region Failover
```bash
# Update DNS to failover to backup region
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://failover.json
```

### Scale Up (emergency)
```bash
# Immediate scale up
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity 10
```

### Invalidate CDN Cache
```bash
# Clear entire cache
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/*"
```

## Documentation

For detailed information:
- **Architecture**: docs/ARCHITECTURE.md
- **Configuration**: docs/CONFIGURATION.md
- **Operations**: docs/OPERATIONS.md
- **Deployment**: docs/DEPLOYMENT.md
- **Summary**: docs/PROJECT_SUMMARY.md

## Support

- Check logs in CloudWatch
- Review CloudWatch dashboards
- Consult documentation in `docs/` directory
- Verify Terraform state: `terraform show`
- Check AWS Service Health Dashboard

## Version

- Project Version: 1.0.0
- Terraform Version: >= 1.5.0
- AWS CLI: Latest
- Status: Production Ready ✅

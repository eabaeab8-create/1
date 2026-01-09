# Global Nodes Infrastructure - Operations Guide

## Table of Contents

1. [Daily Operations](#daily-operations)
2. [Incident Response](#incident-response)
3. [Capacity Planning](#capacity-planning)
4. [Maintenance Procedures](#maintenance-procedures)
5. [Security Operations](#security-operations)
6. [Performance Tuning](#performance-tuning)
7. [Troubleshooting](#troubleshooting)

## Daily Operations

### Health Checks

#### Morning Checklist

```bash
# 1. Check overall system health
aws cloudwatch get-metric-statistics \
    --namespace AWS/ApplicationELB \
    --metric-name HealthyHostCount \
    --dimensions Name=LoadBalancer,Value=<LB_ARN> \
    --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average

# 2. Check Auto Scaling Groups
aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names <ASG_NAME> \
    --query "AutoScalingGroups[].{Name:AutoScalingGroupName,Desired:DesiredCapacity,Actual:Instances|length(@)}"

# 3. Check CDN status
aws cloudfront get-distribution \
    --id <DISTRIBUTION_ID> \
    --query "Distribution.Status"

# 4. Check recent errors
aws logs filter-log-events \
    --log-group-name "/aws/application/global-nodes-infrastructure/dev" \
    --start-time $(date -d '1 hour ago' +%s)000 \
    --filter-pattern "[timestamp, request_id, ..., level=*ERROR*]"

# 5. Check cost trends
aws ce get-cost-and-usage \
    --time-period Start=$(date -d 'yesterday' +%Y-%m-%d),End=$(date +%Y-%m-%d) \
    --granularity DAILY \
    --metrics "BlendedCost" \
    --group-by Type=DIMENSION,Key=SERVICE
```

### Monitoring Dashboards

Access dashboards in AWS Console:
- **Production**: CloudWatch → `global-nodes-infrastructure-prod`
- **Development**: CloudWatch → `global-nodes-infrastructure-dev`

Key metrics to monitor:
- Request count and rate
- Error rate (4XX and 5XX)
- Response time (p50, p90, p99)
- CPU and memory utilization
- Auto Scaling Group instance count
- CDN cache hit ratio
- Data transfer rates

### Log Review

#### Application Logs

```bash
# Stream logs in real-time
aws logs tail /aws/application/global-nodes-infrastructure/dev --follow

# Search for errors in last hour
aws logs filter-log-events \
    --log-group-name /aws/application/global-nodes-infrastructure/dev \
    --start-time $(date -d '1 hour ago' +%s)000 \
    --filter-pattern "[timestamp, ..., level=*ERROR*]"

# Search for specific request ID
aws logs filter-log-events \
    --log-group-name /aws/application/global-nodes-infrastructure/dev \
    --filter-pattern "[..., request_id=*REQUEST_ID*]"
```

#### Load Balancer Logs

```bash
# List recent 5XX errors
aws s3 ls s3://<bucket-name>/AWSLogs/<account-id>/elasticloadbalancing/$(date +%Y/%m/%d)/ --recursive | grep 5

# Download and analyze logs
aws s3 sync s3://<bucket-name>/AWSLogs/<account-id>/elasticloadbalancing/$(date +%Y/%m/%d)/ ./logs/
grep " 5 " logs/*.log | wc -l
```

## Incident Response

### Severity Levels

| Severity | Definition | Response Time |
|----------|------------|---------------|
| S1 | Complete service outage | 15 minutes |
| S2 | Significant degradation | 30 minutes |
| S3 | Minor impact | 1 hour |
| S4 | Low priority | 4 hours |

### Incident Response Procedure

#### 1. Detection & Triage

```bash
# Check alarms
aws cloudwatch describe-alarms \
    --state-value ALARM \
    --query "MetricAlarms[].{Name:AlarmName,Reason:StateReason}"

# Check ASG health
aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names <ASG_NAME>

# Check LB health
aws elbv2 describe-target-health \
    --target-group-arn <TG_ARN>
```

#### 2. Assessment

- Determine scope and impact
- Identify affected users/regions
- Check recent changes (deployments, configuration)
- Review metrics and logs

#### 3. Mitigation

**For S1/S2 Incidents**:

```bash
# Immediate actions:

# 1. Scale up capacity
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity 6

# 2. If US region is down, failover to Europe
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://failover-to-europe.json

# 3. Enable maintenance mode if needed
aws elbv2 modify-listener \
    --listener-arn <LISTENER_ARN> \
    --default-actions Type=fixed-response,FixedResponseConfig={MessageBody="Maintenance",StatusCode=503,ContentType="text/plain"}

# 4. Clear CDN cache if serving bad content
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/*"
```

#### 4. Resolution

```bash
# After fixing the issue:

# 1. Restore normal capacity
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity 2

# 2. Restore DNS routing
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://restore-normal-routing.json

# 3. Verify health
aws elbv2 describe-target-health --target-group-arn <TG_ARN>
```

#### 5. Post-Incident Review

- Create incident report
- Identify root cause
- Implement preventive measures
- Update runbooks

### Common Incidents

#### High CPU Utilization

```bash
# Check CPU utilization
aws cloudwatch get-metric-statistics \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=InstanceId,Value=<INSTANCE_ID> \
    --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average

# Scale up if needed
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity <HIGHER_CAPACITY>

# Or increase instance type (requires launch template update)
```

#### High Memory Usage

```bash
# Check memory metrics (requires CloudWatch agent)
aws cloudwatch get-metric-statistics \
    --namespace CWAgent \
    --metric-name MemoryUtilization \
    --dimensions Name=InstanceId,Value=<INSTANCE_ID> \
    --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average

# Restart affected services via SSM
aws ssm send-command \
    --document-name "AWS-RunShellScript" \
    --targets "Key=instanceids,Values=<INSTANCE_ID>" \
    --parameters 'commands=["systemctl restart httpd"]'
```

#### Load Balancer Unhealthy Hosts

```bash
# Check target health
aws elbv2 describe-target-health \
    --target-group-arn <TG_ARN>

# Check instance logs for issues
aws logs tail /aws/application/global-nodes-infrastructure/dev --follow

# Replace unhealthy instances (ASG does this automatically)
```

#### Database Connection Issues (when added)

```bash
# Check RDS metrics
aws cloudwatch get-metric-statistics \
    --namespace AWS/RDS \
    --metric-name DatabaseConnections \
    --dimensions Name=DBInstanceIdentifier,Value=<DB_ID> \
    --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average

# Check DB instance health
aws rds describe-db-instances --db-instance-identifier <DB_ID>
```

## Capacity Planning

### Capacity Review Process

**Frequency**: Monthly

**Steps**:

1. **Review Current Utilization**
   ```bash
   # Get average CPU utilization over last 30 days
   aws cloudwatch get-metric-statistics \
       --namespace AWS/EC2 \
       --metric-name CPUUtilization \
       --dimensions Name=AutoScalingGroupName,Value=<ASG_NAME> \
       --start-time $(date -u -d '30 days ago' +%Y-%m-%dT%H:%M:%S) \
       --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
       --period 86400 \
       --statistics Average,Maximum,Minimum
   ```

2. **Analyze Traffic Patterns**
   - Review request counts and trends
   - Identify peak hours/days
   - Project growth based on historical data

3. **Evaluate Auto Scaling Effectiveness**
   - Check how often scaling occurred
   - Review instance replacement events
   - Assess if min/max values are appropriate

4. **Plan for Growth**
   - Forecast 3-6 months ahead
   - Consider seasonal variations
   - Plan for marketing events or product launches

5. **Adjust Configuration**

   ```bash
   # Update ASG configuration
   aws autoscaling update-auto-scaling-group \
       --auto-scaling-group-name <ASG_NAME> \
       --min-size <NEW_MIN> \
       --max-size <NEW_MAX> \
       --desired-capacity <NEW_DESIRED>
   ```

### Performance Testing

#### Load Testing

```bash
# Using Apache Bench
ab -n 10000 -c 100 https://yourdomain.com/

# Using locust (Python-based)
locust -f loadtest.py --host=https://yourdomain.com/ --users=1000 --spawn-rate=100

# Monitor during load test
aws cloudwatch get-metric-statistics \
    --namespace AWS/ApplicationELB \
    --metric-name RequestCount \
    --dimensions Name=LoadBalancer,Value=<LB_ARN> \
    --start-time $(date -u -d '10 minutes ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 60 \
    --statistics Sum
```

#### Stress Testing

```bash
# Stress test CPU
aws ssm send-command \
    --document-name "AWS-RunShellScript" \
    --targets "Key=instanceids,Values=<INSTANCE_ID>" \
    --parameters 'commands=["stress --cpu 4 --timeout 300s"]'

# Monitor performance
watch -n 5 'aws cloudwatch get-metric-statistics \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=InstanceId,Value=<INSTANCE_ID> \
    --start-time $(date -u -d '5 minutes ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 60 \
    --statistics Average'
```

## Maintenance Procedures

### Rolling Updates

#### Update Application Code

```bash
# 1. Create new AMI with updated code
# (Use Packer, EC2 Image Builder, or manual process)

# 2. Update launch template
aws ec2 create-launch-template-version \
    --launch-template-name <TEMPLATE_NAME> \
    --source-version $ORIGINAL_VERSION \
    --image-id <NEW_AMI_ID> \
    --version-description "Updated application to v2.0"

# 3. Start instance refresh
aws autoscaling start-instance-refresh \
    --auto-scaling-group-name <ASG_NAME> \
    --preferences '{
        "InstanceWarmup": 300,
        "MinHealthyPercentage": 80,
        "MaxHealthyPercentage": 120
    }'

# 4. Monitor refresh progress
aws autoscaling describe-instance-refreshes \
    --auto-scaling-group-name <ASG_NAME>
```

#### Update Instance Type

```bash
# 1. Update launch template
aws ec2 create-launch-template-version \
    --launch-template-name <TEMPLATE_NAME> \
    --source-version $CURRENT_VERSION \
    --instance-type <NEW_INSTANCE_TYPE>

# 2. Start instance refresh
aws autoscaling start-instance-refresh \
    --auto-scaling-group-name <ASG_NAME>
```

### Security Patching

#### Using Systems Manager Patch Manager

```bash
# 1. Create patch baseline
aws ssm create-patch-baseline \
    --name "GlobalNodesProdBaseline" \
    --approval-rules "PatchRules=[{PatchFilterGroup={PatchFilters=[{Key=PRODUCT,Values=[AmazonLinux2018.09],Key=CLASSIFICATION,Values=[SecurityUpdates,ImportantUpdates]}]},ApproveAfterDays=7}]"

# 2. Create maintenance window
aws ssm create-maintenance-window \
    --name "GlobalNodesProdWindow" \
    --schedule "cron(0 2 ? * SUN *)"

# 3. Register instances to window
aws ssm register-target-with-maintenance-window \
    --window-id <WINDOW_ID> \
    --targets "Key=tag:Environment,Values=prod" \
    --owner-info "InfrastructureTeam"

# 4. Create patch task
aws ssm register-task-with-maintenance-window \
    --window-id <WINDOW_ID> \
    --task-arn "arn:aws:ssm:<region>:<account-id>:window-target/<target-id>" \
    --task-type "RUN_COMMAND" \
    --task-parameters '{"Operation":["Install"]}'
```

#### Manual Patching

```bash
# Install security updates
aws ssm send-command \
    --document-name "AWS-RunShellScript" \
    --targets "Key=tag:Environment,Values=prod" \
    --parameters 'commands=["yum update -y security"]'

# Reboot instances if needed
aws ssm send-command \
    --document-name "AWS-RunShellScript" \
    --targets "Key=tag:Environment,Values=prod" \
    --parameters 'commands=["reboot"]' \
    --max-concurrency "50%" \
    --max-errors "0"
```

### Certificate Rotation

```bash
# 1. Request new certificate in ACM (us-east-1 for CloudFront)
aws acm request-certificate \
    --domain-name yourdomain.com \
    --subject-alternative-names "*.yourdomain.com,www.yourdomain.com" \
    --validation-method DNS

# 2. Validate certificate (add CNAME records from DNS validation)

# 3. Wait for certificate to be issued
aws acm describe-certificate \
    --certificate-arn <CERTIFICATE_ARN> \
    --query "Certificate.Status"

# 4. Update ALB to use new certificate
aws elbv2 modify-listener \
    --listener-arn <LISTENER_ARN> \
    --certificates CertificateArn=<NEW_CERTIFICATE_ARN>

# 5. Update CloudFront distribution
aws cloudfront get-distribution-config --id <DISTRIBUTION_ID> > dist-config.json
# Edit dist-config.json to update certificate ARN
aws cloudfront update-distribution \
    --id <DISTRIBUTION_ID> \
    --distribution-config file://dist-config.json \
    --if-match <ETag>
```

## Security Operations

### Access Management

#### Temporary Access

```bash
# Create temporary access credentials
aws sts get-session-token \
    --duration-seconds 3600 \
    --serial-number arn:aws:iam::<account-id>:mfa/<username> \
    --token-code <MFA_CODE>
```

#### Audit IAM Users

```bash
# List all IAM users
aws iam list-users

# Check for users with access keys
for user in $(aws iam list-users --query "Users[*].UserName" --output text); do
    echo "User: $user"
    aws iam list-access-keys --user-name $user --query "AccessKeyMetadata[*].{Key:AccessKeyId,Status:Status}"
done

# Check for console access without MFA
aws iam get-account-summary --query "SummaryMap.Users"
```

### Security Scanning

#### Vulnerability Scanning

```bash
# Run Amazon Inspector
aws inspector start-assessment-run \
    --assessment-template-arn <TEMPLATE_ARN> \
    --assessment-run-name "WeeklySecurityScan"

# Check findings
aws inspector list-findings \
    --assessment-run-arns <RUN_ARN>
```

#### Security Group Audit

```bash
# Find overly permissive security groups
aws ec2 describe-security-groups \
    --filters "Name=ip-permission.cidr,Values=0.0.0.0/0" \
    --query "SecurityGroups[?IpPermissions[?ToPort==`22` || FromPort==`22`]].{Group:GroupId,Name:GroupName}"

# Check for unused security groups
aws ec2 describe-network-interfaces \
    --query "NetworkInterfaces[].Groups[].GroupId" | sort | uniq -c
```

### Incident Response - Security Breach

#### Step 1: Isolate

```bash
# Revoke all inbound traffic
aws ec2 revoke-security-group-ingress \
    --group-id <SG_ID> \
    --protocol -1 \
    --cidr 0.0.0.0/0

# Or isolate specific instances
aws ec2 modify-instance-attribute \
    --instance-id <INSTANCE_ID> \
    --no-source-dest-check
```

#### Step 2: Investigate

```bash
# Review CloudTrail events
aws cloudtrail lookup-events \
    --lookup-attributes AttributeKey=EventName,AttributeValue=RunInstances \
    --start-time $(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%S)

# Check GuardDuty findings
aws guardduty list-findings --detector-id <DETECTOR_ID>
```

#### Step 3: Remediate

```bash
# Terminate compromised instances
aws ec2 terminate-instances --instance-ids <COMPROMISED_INSTANCE_ID>

# Rotate all credentials
aws iam delete-access-key --user-name <username> --access-key-id <key-id>
aws iam create-access-key --user-name <username>
```

## Performance Tuning

### Auto Scaling Optimization

```bash
# Adjust scaling thresholds based on metrics
aws autoscaling put-scaling-policy \
    --auto-scaling-group-name <ASG_NAME> \
    --policy-name "OptimizedScaleUp" \
    --policy-type TargetTrackingScaling \
    --target-tracking-configuration file://scaling-policy.json

# scaling-policy.json:
{
    "TargetValue": 70.0,
    "PredefinedMetricSpecification": {
        "PredefinedMetricType": "ASGAverageCPUUtilization"
    }
}
```

### CDN Optimization

```bash
# Analyze cache hit ratio
aws cloudwatch get-metric-statistics \
    --namespace AWS/CloudFront \
    --metric-name CacheHitRate \
    --dimensions Name=DistributionId,Value=<DISTRIBUTION_ID> \
    --start-time $(date -u -d '7 days ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 86400 \
    --statistics Average

# If cache hit ratio is low, review cache behavior
aws cloudfront get-distribution-config --id <DISTRIBUTION_ID>
# Adjust cache behaviors to cache more content
```

### Database Optimization (when added)

```bash
# Monitor query performance
aws rds describe-db-log-files \
    --db-instance-identifier <DB_ID> \
    --filename-contains "slowquery"

# Increase instance size if needed
aws rds modify-db-instance \
    --db-instance-identifier <DB_ID> \
    --db-instance-class <NEW_CLASS> \
    --apply-immediately

# Enable Performance Insights
aws rds modify-db-instance \
    --db-instance-identifier <DB_ID> \
    --enable-performance-insights \
    --performance-insights-retention-period 7
```

## Troubleshooting

### Common Issues & Solutions

#### Issue: Instances not joining ASG

**Symptoms**: ASG shows fewer instances than desired capacity

**Investigation**:
```bash
# Check ASG activity history
aws autoscaling describe-scaling-activities \
    --auto-scaling-group-name <ASG_NAME> \
    --max-items 10

# Check EC2 launch logs
aws logs tail /aws/ec2/<instance-id>/system --follow
```

**Solutions**:
1. Verify IAM instance profile permissions
2. Check subnet availability
3. Review launch template configuration
4. Check service quotas

#### Issue: DNS not resolving

**Symptoms**: Domain returns NXDOMAIN or wrong IP

**Investigation**:
```bash
# Check NS records
dig NS yourdomain.com

# Check Route53 configuration
aws route53 list-resource-record-sets \
    --hosted-zone-id <ZONE_ID>

# Test from different locations
for region in us-east-1 eu-west-1 ap-northeast-1; do
    echo "Testing from $region"
    dig @ns-1.awsdns-01.com yourdomain.com
done
```

**Solutions**:
1. Verify NS records at domain registrar
2. Check Route53 health checks
3. Verify TTL settings
4. Clear local DNS cache

#### Issue: CDN serving old content

**Symptoms**: Users see outdated content

**Investigation**:
```bash
# Check cache behavior
aws cloudfront get-distribution --id <DISTRIBUTION_ID>

# Check cache hit ratio
aws cloudwatch get-metric-statistics \
    --namespace AWS/CloudFront \
    --metric-name CacheHitRate \
    --dimensions Name=DistributionId,Value=<DISTRIBUTION_ID> \
    --period 3600 \
    --statistics Average
```

**Solutions**:
```bash
# Invalidate cache
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/*"

# For specific paths
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/path1/*" "/path2/file.html"
```

#### Issue: High latency

**Symptoms**: Slow response times

**Investigation**:
```bash
# Test from CloudWatch Synthetics
aws synthetics describe-canaries

# Check latency by region
aws cloudwatch get-metric-statistics \
    --namespace AWS/ApplicationELB \
    --metric-name TargetResponseTime \
    --dimensions Name=LoadBalancer,Value=<LB_ARN> \
    --period 300 \
    --statistics Average,Maximum

# Check for network latency
mtr -r -c 10 yourdomain.com
```

**Solutions**:
1. Scale up instances
2. Optimize application code
3. Review database queries
4. Check inter-region connectivity
5. Review CDN cache configuration

## Runbooks

### Complete Runbooks available at:
- `docs/runbooks/deployment.md`
- `docs/runbooks/scaling.md`
- `docs/runbooks/recovery.md`
- `docs/runbooks/security.md`

## Escalation Path

1. **Level 1**: On-call engineer (15 min response)
2. **Level 2**: Engineering team lead (30 min response)
3. **Level 3**: CTO/VP Engineering (1 hour response)
4. **Level 4**: AWS Support (Business/Enterprise)

## Communication

### Incident Notification

- **S1/S2**: Page entire team via PagerDuty
- **S3**: Email to on-call team
- **S4**: Create ticket in issue tracker

### Stakeholder Updates

- **S1**: Every 30 minutes
- **S2**: Every hour
- **S3**: Every 4 hours
- **S4**: Next day summary

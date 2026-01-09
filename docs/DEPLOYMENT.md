# Global Nodes Infrastructure - Deployment Guide

This guide provides step-by-step instructions for deploying the global nodes infrastructure across US and Europe regions.

## Prerequisites Checklist

Before starting deployment, ensure you have:

- [ ] Active AWS account with appropriate permissions
- [ ] AWS CLI installed and configured
- [ ] Terraform 1.5.0 or higher installed
- [ ] Registered domain name (for production)
- [ ] Basic understanding of AWS services and Terraform

## Step 1: Environment Setup

### 1.1 Install Required Tools

**AWS CLI** (Mac/Linux):
```bash
# Using pip
pip install awscli

# Or using homebrew (Mac)
brew install awscli

# Verify installation
aws --version
```

**Terraform**:
```bash
# Linux
wget https://releases.hashicorp.com/terraform/1.5.0/terraform_1.5.0_linux_amd64.zip
unzip terraform_1.5.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Mac
brew install terraform

# Verify installation
terraform --version
```

### 1.2 Configure AWS CLI

```bash
aws configure
```

You'll be prompted for:
- AWS Access Key ID
- AWS Secret Access Key
- Default region name: `us-east-1`
- Default output format: `json`

### 1.3 Verify Permissions

Ensure your IAM user has the following permissions:
- AdministratorAccess (recommended for deployment)
- Or at minimum:
  - EC2 full access
  - VPC full access
  - Route53 full access
  - CloudWatch full access
  - S3 access for Terraform state
  - IAM access to create roles

## Step 2: Backend Configuration

### 2.1 Create S3 Bucket for State

```bash
# Create bucket
aws s3api create-bucket \
    --bucket global-infrastructure-tfstate \
    --region us-east-1 \
    --create-bucket-configuration LocationConstraint=us-east-1

# Enable versioning
aws s3api put-bucket-versioning \
    --bucket global-infrastructure-tfstate \
    --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
    --bucket global-infrastructure-tfstate \
    --server-side-encryption-configuration '{
      "Rules": [{
        "ApplyServerSideEncryptionByDefault": {
          "SSEAlgorithm": "AES256"
        }
      }]
    }'

# Block public access
aws s3api put-public-access-block \
    --bucket global-infrastructure-tfstate \
    --public-access-block-configuration '{
      "BlockPublicAcls": true,
      "IgnorePublicAcls": true,
      "BlockPublicPolicy": true,
      "RestrictPublicBuckets": true
    }'
```

### 2.2 Create DynamoDB Table for State Locking

```bash
aws dynamodb create-table \
    --table-name global-infrastructure-locks \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region us-east-1
```

### 2.3 Verify Backend Setup

```bash
# Check bucket
aws s3 ls s3://global-infrastructure-tfstate

# Check table
aws dynamodb describe-table \
    --table-name global-infrastructure-locks \
    --region us-east-1
```

## Step 3: Domain Setup

### 3.1 Register Domain (if needed)

If you don't have a domain:
1. Go to Route53 in AWS Console
2. Click "Registered domains" → "Register domain"
3. Search for and register your domain
4. Wait for domain registration (usually 1-2 days)

### 3.2 Create Hosted Zone

```bash
# Create hosted zone
ZONE_ID=$(aws route53 create-hosted-zone \
    --name yourdomain.com \
    --caller-reference $(date +%s) \
    --query 'HostedZone.Id' \
    --output text)

echo "Created zone: $ZONE_ID"
```

### 3.3 Update Domain Registrar

1. Get NS records from Route53:
   ```bash
   aws route53 get-hosted-zone --id <ZONE_ID> --query 'DelegationSet.NameServers'
   ```

2. Update your domain's NS records at your registrar with these values

3. Wait for DNS propagation (can take up to 48 hours)

### 3.4 Request SSL Certificate

For CloudFront, you must request the certificate in us-east-1:

```bash
# Request certificate
CERT_ARN=$(aws acm request-certificate \
    --region us-east-1 \
    --domain-name yourdomain.com \
    --subject-alternative-names "*.yourdomain.com,www.yourdomain.com" \
    --validation-method DNS \
    --query 'CertificateArn' \
    --output text)

echo "Certificate ARN: $CERT_ARN"
```

### 3.5 Validate Certificate

```bash
# Get validation records
aws acm describe-certificate \
    --region us-east-1 \
    --certificate-arn <CERT_ARN> \
    --query 'Certificate.DomainValidationOptions'

# Add each CNAME record to your Route53 zone
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://validation-records.json
```

Example `validation-records.json`:
```json
{
  "Changes": [{
    "Action": "CREATE",
    "ResourceRecordSet": {
      "Name": "_example.yourdomain.com",
      "Type": "CNAME",
      "TTL": 300,
      "ResourceRecords": [{"Value": "example.awsglobal.com"}]
    }
  }]
}
```

Wait for certificate status to become "ISSUED":
```bash
aws acm describe-certificate \
    --region us-east-1 \
    --certificate-arn <CERT_ARN> \
    --query 'Certificate.Status'
```

## Step 4: Configure Infrastructure

### 4.1 Clone Repository

```bash
git clone <repository-url>
cd global-nodes-infrastructure
```

### 4.2 Copy Variables File

```bash
cd terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars
```

### 4.3 Edit terraform.tfvars

Open `terraform.tfvars` and update the following values:

```hcl
# Required - Update these
project_name       = "my-global-app"
environment        = "dev"
domain_name        = "yourdomain.com"
certificate_arn    = "arn:aws:acm:us-east-1:123456789012:certificate/xxx"

# Optional - Customize as needed
instance_type      = "t3.medium"
min_instance_count = 2
max_instance_count = 6

# Alerting
alarm_email_endpoints = ["admin@yourdomain.com"]
```

### 4.4 Validate Configuration

```bash
terraform validate
```

## Step 5: Deploy Infrastructure

### Option A: Using Deployment Script

```bash
cd ../../scripts
./deploy.sh dev
```

The script will:
1. Initialize Terraform
2. Validate configuration
3. Show deployment plan
4. Ask for confirmation
5. Apply changes
6. Show outputs
7. Run health checks

### Option B: Manual Deployment

```bash
cd ../terraform/environments/dev

# Initialize Terraform
terraform init -upgrade

# Review plan
terraform plan -out=tfplan

# Apply changes
terraform apply tfplan
```

## Step 6: Verify Deployment

### 6.1 Check Outputs

```bash
terraform output
```

You should see:
- `us_vpc_id`: US VPC ID
- `europe_vpc_id`: Europe VPC ID
- `us_lb_dns`: US Load Balancer DNS name
- `europe_lb_dns`: Europe Load Balancer DNS name
- `cdn_domain_name`: CloudFront distribution domain name
- And other important identifiers

### 6.2 Test Load Balancers

```bash
# Test US load balancer
curl http://<US_LB_DNS>

# Test Europe load balancer
curl http://<EUROPE_LB_DNS>
```

Expected response:
```html
<h1>Global Nodes Infrastructure</h1>
<p>Region: us-east-1</p>
<p>Environment: dev</p>
<p>Hostname: i-xxxxxxxx</p>
<p>Timestamp: 2024-01-09 12:00:00</p>
```

### 6.3 Test DNS Resolution

```bash
# Test US region
dig us.yourdomain.com

# Test Europe region
dig europe.yourdomain.com

# Test CDN
dig yourdomain.com
```

### 6.4 Verify CloudWatch Dashboard

1. Open AWS Console
2. Navigate to CloudWatch → Dashboards
3. Select `global-nodes-infrastructure-dev`
4. Verify metrics are showing data

### 6.5 Test Auto Scaling

```bash
# Check current instance count
aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names <ASG_NAME>

# Manually scale up
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity 4

# Wait a few minutes and verify
aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names <ASG_NAME>

# Scale back down
aws autoscaling set-desired-capacity \
    --auto-scaling-group-name <ASG_NAME> \
    --desired-capacity 2
```

## Step 7: Configure CDN (if enabled)

### 7.1 Verify CloudFront Distribution

```bash
# Get distribution status
aws cloudfront get-distribution \
    --id <DISTRIBUTION_ID> \
    --query "Distribution.Status"

# Wait until status is "Deployed"
```

### 7.2 Update DNS to Point to CloudFront

```bash
# Create A record for root domain pointing to CloudFront
aws route53 change-resource-record-sets \
    --hosted-zone-id <ZONE_ID> \
    --change-batch file://cdn-records.json
```

Example `cdn-records.json`:
```json
{
  "Changes": [{
    "Action": "UPSERT",
    "ResourceRecordSet": {
      "Name": "yourdomain.com",
      "Type": "A",
      "AliasTarget": {
        "HostedZoneId": "Z2FDTNDATAQYW2",
        "DNSName": "<CLOUDFRONT_DISTRIBUTION_NAME>",
        "EvaluateTargetHealth": true
      }
    }
  }]
}
```

### 7.3 Test CDN

```bash
curl https://yourdomain.com
```

### 7.4 Invalidate Cache (if needed)

```bash
# Invalidate entire cache
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/*"

# Invalidate specific paths
aws cloudfront create-invalidation \
    --distribution-id <DISTRIBUTION_ID> \
    --paths "/path1/*" "/path2/file.html"
```

## Step 8: Set Up Monitoring Alerts

### 8.1 Configure SNS Topic

```bash
# Get SNS topic ARN
SNS_ARN=$(terraform output sns_topic_arn)

# Subscribe email to topic
aws sns subscribe \
    --topic-arn $SNS_ARN \
    --protocol email \
    --notification-endpoint admin@yourdomain.com
```

### 8.2 Confirm Subscription

Check your email and click the confirmation link.

### 8.3 Test Alerts

```bash
# Create a test alarm
aws cloudwatch put-metric-alarm \
    --alarm-name test-alarm \
    --alarm-description "Test alarm" \
    --metric-name CPUUtilization \
    --namespace AWS/EC2 \
    --statistic Average \
    --period 300 \
    --threshold 10 \
    --comparison-operator GreaterThanThreshold \
    --evaluation-periods 1 \
    --alarm-actions $SNS_ARN

# Wait for notification
# Delete test alarm
aws cloudwatch delete-alarms --alarm-names test-alarm
```

## Step 9: Production Deployment

### 9.1 Prepare Production Environment

```bash
cd terraform/environments/prod
cp ../dev/terraform.tfvars.example terraform.tfvars
```

### 9.2 Update Production Variables

Edit `terraform.tfvars` with production values:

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

### 9.3 Deploy Production

```bash
terraform init
terraform plan -out=tfplan
# Review carefully!
terraform apply tfplan
```

### 9.4 Production Checklist

- [ ] All health checks passing
- [ ] DNS properly configured
- [ ] SSL certificates valid
- [ ] CDN working correctly
- [ ] Monitoring alerts configured
- [ ] Backup procedures tested
- [ ] Disaster recovery plan documented
- [ ] Team trained on operations

## Step 10: Post-Deployment Tasks

### 10.1 Set Up Regular Backups

```bash
# Add to cron job (weekly at 2 AM Sunday)
crontab -e

# Add this line:
0 2 * * 0 /path/to/scripts/backup.sh prod >> /var/log/infrastructure-backup.log 2>&1
```

### 10.2 Configure Cost Alerts

1. Go to AWS Budgets in the Console
2. Create a budget for monthly costs
3. Set alert thresholds (e.g., 80%, 100%, 120%)
4. Add notification email

### 10.3 Enable Security Features

```bash
# Enable GuardDuty (optional but recommended)
aws guardduty create-detector \
    --enable \
    --dataSources '{S3Logs:{Enable:true},Kubernetes:{AuditLogs:{Enable:true}}}'
```

### 10.4 Document Access

Create a secure document with:
- AWS account ID
- Environment URLs
- Important ARNs
- Access credentials (stored securely)
- Emergency contacts

## Troubleshooting

### Issue: Terraform init fails

**Error**: Backend configuration error

**Solution**:
```bash
# Verify S3 bucket exists
aws s3 ls s3://global-infrastructure-tfstate

# Verify DynamoDB table exists
aws dynamodb describe-table --table-name global-infrastructure-locks

# Check AWS credentials
aws sts get-caller-identity
```

### Issue: Apply fails with permission error

**Error**: AccessDenied or UnauthorizedOperation

**Solution**:
1. Verify IAM user has required permissions
2. Check if you're using the correct AWS profile
3. Ensure no service quotas are exceeded

### Issue: Instances not starting

**Error**: Instances pending or failing to start

**Solution**:
```bash
# Check instance status
aws ec2 describe-instance-status --instance-ids <INSTANCE_ID>

# Check CloudTrail for errors
aws cloudtrail lookup-events \
    --lookup-attributes AttributeKey=ResourceName,AttributeValue=<INSTANCE_ID>

# Review user data logs
aws ssm get-command-invocation --command-id <COMMAND_ID> --instance-id <INSTANCE_ID>
```

### Issue: DNS not resolving

**Error**: NXDOMAIN or wrong IP address

**Solution**:
```bash
# Check NS records at registrar
dig NS yourdomain.com

# Verify Route53 records
aws route53 list-resource-record-sets --hosted-zone-id <ZONE_ID>

# Check CloudFront distribution status
aws cloudfront get-distribution --id <DISTRIBUTION_ID>
```

## Cleanup

If you need to destroy the infrastructure:

```bash
# Using destroy script
./scripts/destroy.sh dev

# Or manually
cd terraform/environments/dev
terraform plan -destroy -out=tfplan
terraform apply tfplan
```

## Next Steps

- Review [Architecture Documentation](ARCHITECTURE.md)
- Learn about [Operations](OPERATIONS.md)
- Set up CI/CD pipeline for automated deployments
- Implement additional monitoring and alerting
- Plan for disaster recovery testing

## Support

For issues or questions:
1. Check the logs in CloudWatch
2. Review Terraform state
3. Consult AWS documentation
4. Open an issue in the repository

## Security Best Practices

- Use separate AWS accounts for dev and prod
- Implement MFA for all IAM users
- Regularly rotate access keys
- Use IAM roles instead of long-term credentials
- Enable CloudTrail for audit logging
- Regular security audits and penetration testing

## Cost Optimization

- Use Reserved Instances for predictable workloads
- Implement Savings Plans for better pricing
- Right-size instances based on utilization
- Optimize CloudFront cache hit ratio
- Set up budget alerts to control costs
- Regularly review and clean up unused resources

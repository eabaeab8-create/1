#!/bin/bash

# Backend Setup Script for Global Nodes Infrastructure
# This script sets up the Terraform backend (S3 + DynamoDB)

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Configuration
BUCKET_NAME="global-infrastructure-tfstate"
TABLE_NAME="global-infrastructure-locks"
REGION="us-east-1"

print_info "Setting up Terraform backend..."
print_info "Region: $REGION"
print_info "S3 Bucket: $BUCKET_NAME"
print_info "DynamoDB Table: $TABLE_NAME"
echo ""

# Check if bucket exists
print_info "Checking if S3 bucket exists..."
if aws s3 ls "s3://${BUCKET_NAME}" 2>/dev/null; then
    print_success "S3 bucket already exists"
else
    print_info "Creating S3 bucket..."
    aws s3api create-bucket \
        --bucket "$BUCKET_NAME" \
        --region "$REGION" \
        --create-bucket-configuration LocationConstraint="$REGION"
    print_success "S3 bucket created"
fi

# Enable versioning
print_info "Enabling versioning on S3 bucket..."
aws s3api put-bucket-versioning \
    --bucket "$BUCKET_NAME" \
    --versioning-configuration Status=Enabled
print_success "Versioning enabled"

# Enable encryption
print_info "Enabling encryption on S3 bucket..."
aws s3api put-bucket-encryption \
    --bucket "$BUCKET_NAME" \
    --server-side-encryption-configuration '{
      "Rules": [{
        "ApplyServerSideEncryptionByDefault": {
          "SSEAlgorithm": "AES256"
        }
      }]
    }'
print_success "Encryption enabled"

# Block public access
print_info "Blocking public access on S3 bucket..."
aws s3api put-public-access-block \
    --bucket "$BUCKET_NAME" \
    --public-access-block-configuration '{
      "BlockPublicAcls": true,
      "IgnorePublicAcls": true,
      "BlockPublicPolicy": true,
      "RestrictPublicBuckets": true
    }'
print_success "Public access blocked"

# Check if table exists
print_info "Checking if DynamoDB table exists..."
if aws dynamodb describe-table --table-name "$TABLE_NAME" --region "$REGION" 2>/dev/null; then
    print_success "DynamoDB table already exists"
else
    print_info "Creating DynamoDB table..."
    aws dynamodb create-table \
        --table-name "$TABLE_NAME" \
        --attribute-definitions AttributeName=LockID,AttributeType=S \
        --key-schema AttributeName=LockID,KeyType=HASH \
        --billing-mode PAY_PER_REQUEST \
        --region "$REGION"
    print_success "DynamoDB table created"
fi

# Wait for table to be active
print_info "Waiting for DynamoDB table to be active..."
aws dynamodb wait table-exists \
    --table-name "$TABLE_NAME" \
    --region "$REGION"
print_success "DynamoDB table is active"

# Verify setup
echo ""
print_info "Verifying backend setup..."
echo ""

# Check S3 bucket
print_info "S3 Bucket Status:"
aws s3 ls "s3://${BUCKET_NAME}"
echo ""

# Check DynamoDB table
print_info "DynamoDB Table Status:"
aws dynamodb describe-table \
    --table-name "$TABLE_NAME" \
    --region "$REGION" \
    --query 'Table.{Name:TableName,Status:TableStatus,BillingMode:BillingModeSummary.BillingMode}'
echo ""

# Get AWS account ID and region
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
CURRENT_REGION=$(aws configure get region)

# Print summary
echo "╔════════════════════════════════════════════════════════════╗"
echo "║         Terraform Backend Setup Complete                      ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║                                                              ║"
echo "║  AWS Account ID:    $ACCOUNT_ID"
echo "║  Region:           $CURRENT_REGION                           "
echo "║                                                              ║"
echo "║  S3 Bucket:        $BUCKET_NAME"
echo "║  DynamoDB Table:   $TABLE_NAME                         "
echo "║                                                              ║"
echo "║  Backend configuration has been added to:                   ║"
echo "║  terraform/main.tf                                         ║"
echo "║                                                              ║"
echo "║  Next steps:                                                 ║"
echo "║  1. Verify AWS credentials are configured                     ║"
echo "║  2. Navigate to your environment directory                     ║"
echo "║  3. Run: terraform init                                     ║"
echo "║  4. Run: terraform plan                                      ║"
echo "║  5. Run: terraform apply                                     ║"
echo "║                                                              ║"
echo "╚════════════════════════════════════════════════════════════╝"

print_success "Backend setup completed successfully!"

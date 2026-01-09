#!/bin/bash

# Global Nodes Infrastructure Destroy Script
# This script destroys the infrastructure for a specific environment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Default values
ENVIRONMENT=${1:-dev}
TERRAFORM_DIR="./terraform/environments/${ENVIRONMENT}"

# Check if environment directory exists
if [ ! -d "$TERRAFORM_DIR" ]; then
    print_error "Environment directory not found: $TERRAFORM_DIR"
    exit 1
fi

# Validate environment
if [ "$ENVIRONMENT" != "dev" ] && [ "$ENVIRONMENT" != "prod" ]; then
    print_error "Invalid environment. Must be 'dev' or 'prod'"
    exit 1
fi

print_warning "⚠️  WARNING: This will destroy all infrastructure for environment: $ENVIRONMENT"
print_warning "⚠️  This action is IRREVERSIBLE"
print_info ""
print_info "Resources that will be destroyed:"
print_info "  - VPCs and networking components"
print_info "  - EC2 instances and Auto Scaling Groups"
print_info "  - Load balancers"
print_info "  - CDN distributions"
print_info "  - DNS records"
print_info "  - Monitoring and logging resources"
print_info ""

# Confirm destruction
read -p "Are you sure you want to proceed? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    print_info "Destruction cancelled"
    exit 0
fi

# Navigate to environment directory
cd "$TERRAFORM_DIR"

# Step 1: Initialize Terraform
print_info "Initializing Terraform..."
terraform init -upgrade
print_success "Terraform initialized"

# Step 2: Plan destruction
print_info "Planning destruction..."
terraform plan -destroy -out=tfplan
print_success "Destruction plan created"

# Step 3: Confirm and destroy
print_info "Review the plan above. Destroy? (yes/no)"
read -r response
if [ "$response" = "yes" ]; then
    print_info "Destroying infrastructure..."
    terraform apply tfplan
    print_success "Infrastructure destroyed successfully"
else
    print_info "Destruction cancelled by user"
    exit 0
fi

print_success "Cleanup completed!"

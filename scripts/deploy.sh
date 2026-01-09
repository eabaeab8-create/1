#!/bin/bash

# Global Nodes Infrastructure Deployment Script
# This script automates the deployment of global infrastructure across US and Europe regions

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

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Default values
ENVIRONMENT=${1:-dev}
REGION=${2:-us-east-1}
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

print_info "Starting deployment for environment: $ENVIRONMENT"
print_info "Primary region: $REGION"

# Step 1: Initialize Terraform
print_info "Initializing Terraform..."
cd "$TERRAFORM_DIR"
terraform init -upgrade
print_success "Terraform initialized"

# Step 2: Validate configuration
print_info "Validating Terraform configuration..."
terraform validate
print_success "Configuration validated"

# Step 3: Plan infrastructure
print_info "Planning infrastructure changes..."
terraform plan -out=tfplan -var="environment=$ENVIRONMENT"
print_success "Plan created"

# Step 4: Review and apply
print_info "Review the plan above. Apply? (y/n)"
read -r response
if [ "$response" = "y" ]; then
    print_info "Applying infrastructure changes..."
    terraform apply tfplan
    print_success "Infrastructure deployed successfully"
else
    print_info "Deployment cancelled by user"
    exit 0
fi

# Step 5: Display outputs
print_info "Deployment outputs:"
terraform output

# Step 6: Wait for resources to be ready
print_info "Waiting for resources to be ready..."
sleep 30

# Step 7: Run initial checks
print_info "Running initial health checks..."
if command -v curl &> /dev/null; then
    US_LB_DNS=$(terraform output -raw us_lb_dns 2>/dev/null || echo "")
    EUROPE_LB_DNS=$(terraform output -raw europe_lb_dns 2>/dev/null || echo "")

    if [ -n "$US_LB_DNS" ]; then
        print_info "Checking US load balancer at $US_LB_DNS..."
        if curl -s -o /dev/null -w "%{http_code}" "http://$US_LB_DNS" | grep -q "200"; then
            print_success "US load balancer is healthy"
        else
            print_error "US load balancer check failed (may still be initializing)"
        fi
    fi

    if [ -n "$EUROPE_LB_DNS" ]; then
        print_info "Checking Europe load balancer at $EUROPE_LB_DNS..."
        if curl -s -o /dev/null -w "%{http_code}" "http://$EUROPE_LB_DNS" | grep -q "200"; then
            print_success "Europe load balancer is healthy"
        else
            print_error "Europe load balancer check failed (may still be initializing)"
        fi
    fi
fi

print_success "Deployment completed!"
print_info "Next steps:"
echo "  1. Verify DNS propagation for your domain"
echo "  2. Configure SSL/TLS certificates"
echo "  3. Set up monitoring alerts"
echo "  4. Review CloudWatch dashboards"
echo "  5. Test failover and routing"

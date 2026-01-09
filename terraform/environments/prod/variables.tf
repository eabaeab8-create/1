variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
  default     = "global-nodes-infrastructure"
}

variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
  default     = "prod"
}

variable "primary_region" {
  description = "Primary AWS region (US)"
  type        = string
  default     = "us-east-1"
}

variable "europe_region" {
  description = "Europe AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "vpc_cidr_us" {
  description = "CIDR block for US VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "vpc_cidr_europe" {
  description = "CIDR block for Europe VPC"
  type        = string
  default     = "10.11.0.0/16"
}

variable "availability_zones_us" {
  description = "Availability zones in US region"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "availability_zones_europe" {
  description = "Availability zones in Europe region"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
}

variable "instance_type" {
  description = "EC2 instance type for application servers"
  type        = string
  default     = "t3.large"
}

variable "min_instance_count" {
  description = "Minimum number of instances in ASG"
  type        = number
  default     = 3
}

variable "max_instance_count" {
  description = "Maximum number of instances in ASG"
  type        = number
  default     = 10
}

variable "desired_capacity_us" {
  description = "Desired capacity for US ASG"
  type        = number
  default     = 4
}

variable "desired_capacity_europe" {
  description = "Desired capacity for Europe ASG"
  type        = number
  default     = 3
}

variable "domain_name" {
  description = "Root domain name for Route53"
  type        = string
}

variable "create_route53_zone" {
  description = "Create Route53 hosted zone"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Existing Route53 zone ID"
  type        = string
  default     = ""
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS"
  type        = string
}

variable "key_name" {
  description = "EC2 key pair name for SSH access"
  type        = string
  default     = ""
}

variable "enable_monitoring" {
  description = "Enable detailed monitoring and alerting"
  type        = bool
  default     = true
}

variable "enable_cdn" {
  description = "Enable CloudFront CDN"
  type        = bool
  default     = true
}

variable "aliases" {
  description = "List of CNAME aliases for CDN"
  type        = list(string)
  default     = []
}

variable "alarm_email_endpoints" {
  description = "List of email addresses for alarm notifications"
  type        = list(string)
  default     = []
}

variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
  default     = "global-nodes-infrastructure"
}

variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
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
  default     = "10.0.0.0/16"
}

variable "vpc_cidr_europe" {
  description = "CIDR block for Europe VPC"
  type        = string
  default     = "10.1.0.0/16"
}

variable "availability_zones_us" {
  description = "Availability zones in US region"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "availability_zones_europe" {
  description = "Availability zones in Europe region"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
}

variable "instance_type" {
  description = "EC2 instance type for application servers"
  type        = string
  default     = "t3.medium"
}

variable "min_instance_count" {
  description = "Minimum number of instances in ASG"
  type        = number
  default     = 2
}

variable "max_instance_count" {
  description = "Maximum number of instances in ASG"
  type        = number
  default     = 6
}

variable "domain_name" {
  description = "Root domain name for Route53"
  type        = string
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

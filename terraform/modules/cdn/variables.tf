variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "origin_domains" {
  description = "List of origin domains"
  type        = list(string)
}

variable "certificate_arn" {
  description = "ACM certificate ARN (must be in us-east-1)"
  type        = string
  default     = ""
}

variable "aliases" {
  description = "List of CNAME aliases"
  type        = list(string)
  default     = []
}

variable "enable_ipv6" {
  description = "Enable IPv6"
  type        = bool
  default     = true
}

variable "default_ttl" {
  description = "Default time to live"
  type        = number
  default     = 86400
}

variable "min_ttl" {
  description = "Minimum time to live"
  type        = number
  default     = 0
}

variable "max_ttl" {
  description = "Maximum time to live"
  type        = number
  default     = 31536000
}

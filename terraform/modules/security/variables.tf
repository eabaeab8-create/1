variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "log_groups" {
  description = "List of log group ARNs to allow write access"
  type        = list(string)
  default     = []
}

variable "s3_buckets" {
  description = "List of S3 bucket ARNs to allow access"
  type        = list(string)
  default     = []
}

variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "asg_names" {
  description = "List of Auto Scaling Group names"
  type        = list(string)
  default     = []
}

variable "lb_arns" {
  description = "List of Load Balancer ARNs"
  type        = list(string)
  default     = []
}

variable "alarm_actions" {
  description = "List of SNS topic ARNs for alarm actions"
  type        = list(string)
  default     = []
}

variable "enable_dashboard" {
  description = "Enable CloudWatch dashboard"
  type        = bool
  default     = true
}

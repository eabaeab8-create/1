output "log_group_application" {
  description = "Application log group name"
  value       = aws_cloudwatch_log_group.application.name
}

output "log_group_nginx" {
  description = "Nginx log group name"
  value       = aws_cloudwatch_log_group.nginx.name
}

output "log_group_vpc" {
  description = "VPC log group name"
  value       = aws_cloudwatch_log_group.vpc.name
}

output "log_group_arns" {
  description = "List of log group ARNs"
  value = [
    aws_cloudwatch_log_group.application.arn,
    aws_cloudwatch_log_group.nginx.arn,
    aws_cloudwatch_log_group.vpc.arn
  ]
}

output "dashboard_arn" {
  description = "CloudWatch dashboard ARN"
  value       = var.enable_dashboard ? aws_cloudwatch_dashboard.main[0].dashboard_arn : null
}

output "sns_topic_arn" {
  description = "SNS topic ARN for alarms"
  value       = aws_sns_topic.alarms.arn
}

output "alarm_arns" {
  description = "List of alarm ARNs"
  value = compact(
    concat(
      aws_cloudwatch_metric_alarm.asg_high_cpu[*].arn,
      aws_cloudwatch_metric_alarm.asg_memory_utilization[*].arn,
      aws_cloudwatch_metric_alarm.lb_unhealthy_hosts[*].arn,
      aws_cloudwatch_metric_alarm.lb_5xx_errors[*].arn,
      aws_cloudwatch_metric_alarm.lb_response_time[*].arn
    )
  )
}

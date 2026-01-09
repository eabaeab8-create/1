resource "aws_cloudwatch_log_group" "application" {
  name              = "/aws/application/${var.project_name}/${var.environment}"
  retention_in_days = 14

  tags = {
    Name        = "${var.project_name}-${var.environment}-app-logs"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_cloudwatch_log_group" "nginx" {
  name              = "/aws/nginx/${var.project_name}/${var.environment}"
  retention_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-nginx-logs"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_cloudwatch_log_group" "vpc" {
  name              = "/aws/vpc/${var.project_name}/${var.environment}"
  retention_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-vpc-logs"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_cloudwatch_metric_alarm" "asg_high_cpu" {
  count              = length(var.asg_names)
  alarm_name         = "${var.project_name}-${var.environment}-asg-${count.index}-high-cpu"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "2"
  metric_name        = "CPUUtilization"
  namespace          = "AWS/EC2"
  period             = "300"
  statistic          = "Average"
  threshold          = "75"
  alarm_description  = "This metric monitors EC2 CPU utilization"
  alarm_actions      = var.alarm_actions

  dimensions = {
    AutoScalingGroupName = var.asg_names[count.index]
  }
}

resource "aws_cloudwatch_metric_alarm" "asg_memory_utilization" {
  count              = length(var.asg_names)
  alarm_name         = "${var.project_name}-${var.environment}-asg-${count.index}-high-memory"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "2"
  metric_name        = "MemoryUtilization"
  namespace          = "CWAgent"
  period             = "300"
  statistic          = "Average"
  threshold          = "80"
  alarm_description  = "This metric monitors memory utilization"
  alarm_actions      = var.alarm_actions

  dimensions = {
    AutoScalingGroupName = var.asg_names[count.index]
  }
}

resource "aws_cloudwatch_metric_alarm" "lb_unhealthy_hosts" {
  count              = length(var.lb_arns)
  alarm_name         = "${var.project_name}-${var.environment}-lb-${count.index}-unhealthy-hosts"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name        = "UnHealthyHostCount"
  namespace          = "AWS/ApplicationELB"
  period             = "60"
  statistic          = "Average"
  threshold          = "1"
  alarm_description  = "This metric monitors unhealthy hosts"
  alarm_actions      = var.alarm_actions

  dimensions = {
    LoadBalancer = var.lb_arns[count.index]
    TargetGroup  = var.lb_arns[count.index]
  }
}

resource "aws_cloudwatch_metric_alarm" "lb_5xx_errors" {
  count              = length(var.lb_arns)
  alarm_name         = "${var.project_name}-${var.environment}-lb-${count.index}-5xx-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "HTTPCode_ELB_5XX_Count"
  namespace          = "AWS/ApplicationELB"
  period             = "60"
  statistic          = "Sum"
  threshold          = "50"
  alarm_description  = "This metric monitors 5XX errors"
  alarm_actions      = var.alarm_actions

  dimensions = {
    LoadBalancer = var.lb_arns[count.index]
  }
}

resource "aws_cloudwatch_metric_alarm" "lb_response_time" {
  count              = length(var.lb_arns)
  alarm_name         = "${var.project_name}-${var.environment}-lb-${count.index}-high-response-time"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name        = "TargetResponseTime"
  namespace          = "AWS/ApplicationELB"
  period             = "60"
  statistic          = "Average"
  threshold          = "5"
  alarm_description  = "This metric monitors response time"
  alarm_actions      = var.alarm_actions

  dimensions = {
    LoadBalancer = var.lb_arns[count.index]
  }
}

resource "aws_cloudwatch_dashboard" "main" {
  count = var.enable_dashboard ? 1 : 0
  dashboard_name = "${var.project_name}-${var.environment}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", {"stat": "Sum", "period": 60}, {"label": "Total Requests"}],
            [".", "TargetResponseTime", {"stat": "Average", "period": 60}, {"label": "Avg Response Time"}],
            [".", "HTTPCode_ELB_5XX_Count", {"stat": "Sum", "period": 60}, {"label": "5XX Errors"}]
          ]
          period = 60
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "Load Balancer Metrics"
          view   = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", "${var.asg_names[0]}", {"stat": "Average", "period": 300}, {"label": "US - Avg CPU"}],
            ["...", "${length(var.asg_names) > 1 ? var.asg_names[1] : var.asg_names[0]}", {"stat": "Average", "period": 300}, {"label": "Europe - Avg CPU"}]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "Instance CPU Utilization"
          view   = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", "${var.asg_names[0]}", {"stat": "Average", "period": 60}, {"label": "US - In Service"}],
            ["...", "${length(var.asg_names) > 1 ? var.asg_names[1] : var.asg_names[0]}", {"stat": "Average", "period": 60}, {"label": "Europe - In Service"}]
          ]
          period = 60
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "Auto Scaling Group Size"
          view   = "timeSeries"
        }
      },
      {
        type   = "log"
        x      = 0
        y      = 18
        width  = 24
        height = 6

        properties = {
          logGroupName  = aws_cloudwatch_log_group.application.name
          region        = data.aws_region.current.name
          title         = "Application Logs"
          view          = "table"
          showDateColumn = true
        }
      }
    ]
  })
}

data "aws_region" "current" {}

resource "aws_sns_topic" "alarms" {
  name = "${var.project_name}-${var.environment}-alarms"

  tags = {
    Name        = "${var.project_name}-${var.environment}-alarms-topic"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_sns_topic_subscription" "email" {
  count     = length(var.alarm_email_endpoints)
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email_endpoints[count.index]
}

variable "alarm_email_endpoints" {
  description = "List of email endpoints for SNS notifications"
  type        = list(string)
  default     = []
}

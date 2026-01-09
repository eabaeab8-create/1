output "us_vpc_id" {
  description = "US VPC ID"
  value       = module.vpc_us.vpc_id
}

output "europe_vpc_id" {
  description = "Europe VPC ID"
  value       = module.vpc_europe.vpc_id
}

output "us_lb_dns" {
  description = "US Load Balancer DNS name"
  value       = module.loadbalancer_us.lb_dns_name
}

output "europe_lb_dns" {
  description = "Europe Load Balancer DNS name"
  value       = module.loadbalancer_europe.lb_dns_name
}

output "cdn_domain_name" {
  description = "CDN distribution domain name"
  value       = module.cdn.cdn_domain_name
}

output "vpc_peering_id" {
  description = "VPC peering connection ID"
  value       = aws_vpc_peering_connection.us_europe.id
}

output "us_asg_name" {
  description = "US Auto Scaling Group name"
  value       = module.compute_us.asg_name
}

output "europe_asg_name" {
  description = "Europe Auto Scaling Group name"
  value       = module.compute_europe.asg_name
}

output "sns_topic_arn" {
  description = "SNS topic ARN for alarms"
  value       = module.monitoring_global.sns_topic_arn
}

output "route53_zone_id" {
  description = "Route53 hosted zone ID"
  value       = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
}

output "kms_key_logs" {
  description = "KMS key ID for logs encryption"
  value       = module.security_us.kms_key_id_logs
}

output "kms_key_secrets" {
  description = "KMS key ID for secrets encryption"
  value       = module.security_us.kms_key_id_secrets
}

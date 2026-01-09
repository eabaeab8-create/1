output "cdn_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.main.id
}

output "cdn_domain_name" {
  description = "CloudFront distribution domain name"
  value       = aws_cloudfront_distribution.main.domain_name
}

output "cdn_arn" {
  description = "CloudFront distribution ARN"
  value       = aws_cloudfront_distribution.main.arn
}

output "cdn_status" {
  description = "CloudFront distribution status"
  value       = aws_cloudfront_distribution.main.status
}

output "oac_id" {
  description = "Origin Access Control ID"
  value       = aws_cloudfront_origin_access_control.main.id
}

output "cache_policy_id" {
  description = "Cache policy ID"
  value       = aws_cloudfront_cache_policy.optimized.id
}

output "origin_request_policy_id" {
  description = "Origin request policy ID"
  value       = aws_cloudfront_origin_request_policy.optimized.id
}

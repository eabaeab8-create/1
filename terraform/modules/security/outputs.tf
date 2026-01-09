output "instance_profile_name" {
  description = "Name of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2_instance.name
}

output "instance_profile_arn" {
  description = "ARN of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2_instance.arn
}

output "role_name" {
  description = "Name of the EC2 IAM role"
  value       = aws_iam_role.ec2_instance.name
}

output "role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2_instance.arn
}

output "kms_key_id_logs" {
  description = "KMS key ID for logs encryption"
  value       = aws_kms_key.logs.key_id
}

output "kms_key_id_secrets" {
  description = "KMS key ID for secrets encryption"
  value       = aws_kms_key.secrets.key_id
}

output "s3_bucket_name" {
  description = "S3 bucket for kOps state"
  value       = aws_s3_bucket.kops_state.bucket
}

output "iam_role_name" {
  description = "IAM role name for kOps"
  value       = aws_iam_role.kops.name
}
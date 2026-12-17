output "state_bucket_name" {
  description = "Pass this to each environment: terraform init -backend-config=\"bucket=<name>\""
  value       = aws_s3_bucket.state.id
}

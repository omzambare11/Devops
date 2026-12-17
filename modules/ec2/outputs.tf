output "instance_id" {
  description = "ID of the EC2 instance."
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "Public IP address (null if none was assigned)."
  value       = aws_instance.this.public_ip
}

output "private_ip" {
  description = "Private IP address."
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "ID of the instance's security group."
  value       = aws_security_group.this.id
}

output "iam_role_name" {
  description = "Name of the instance's IAM role, for attaching more policies."
  value       = aws_iam_role.this.name
}

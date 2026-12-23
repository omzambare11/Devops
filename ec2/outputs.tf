output "instance_id" {
  description = "ID of the server. Connect with: aws ssm start-session --target <id>"
  value       = module.web.instance_id
}

output "public_ip" {
  description = "Public IP of the server."
  value       = module.web.public_ip
}

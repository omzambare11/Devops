output "web_instance_id" {
  description = "ID of the web server. Connect with: aws ssm start-session --target <id>"
  value       = module.web.instance_id
}

output "web_public_ip" {
  description = "Public IP of the web server."
  value       = module.web.public_ip
}

output "assets_bucket_name" {
  description = "Name of the assets bucket."
  value       = module.assets.bucket_id
}

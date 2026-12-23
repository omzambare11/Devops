output "repository_name" {
  description = "Name of the repository."
  value       = module.repository.repository_name
}

output "repository_url" {
  description = "Address used to tag, push and pull images."
  value       = module.repository.repository_url
}

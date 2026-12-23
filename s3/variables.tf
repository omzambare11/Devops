variable "project" {
  description = "Project name, used in resource names and tags."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, prod, ...)."
  type        = string
}

variable "region" {
  description = "AWS region."
  type        = string
  default     = "ap-south-1"
}

variable "force_destroy" {
  description = "Let terraform destroy delete the bucket even when it has objects."
  type        = bool
  default     = false
}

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

variable "instance_type" {
  description = "EC2 instance type for the web server."
  type        = string
  default     = "t3.micro"
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to SSH in. Leave empty and use SSM Session Manager."
  type        = list(string)
  default     = []
}

variable "bucket_force_destroy" {
  description = "Let terraform destroy delete the bucket even when it has objects."
  type        = bool
  default     = false
}

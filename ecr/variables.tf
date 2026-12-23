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

variable "image_name" {
  description = "Name of the image this repository stores."
  type        = string
  default     = "nginx"
}

variable "force_delete" {
  description = "Let terraform destroy delete the repository even when it has images."
  type        = bool
  default     = false
}

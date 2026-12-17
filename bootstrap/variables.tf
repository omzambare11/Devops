variable "project" {
  description = "Project name, used in the state bucket name."
  type        = string
  default     = "om"
}

variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "ap-south-1"
}

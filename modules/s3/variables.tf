variable "bucket_prefix" {
  description = "Prefix for the bucket name; AWS adds a random suffix."
  type        = string
}

variable "force_destroy" {
  description = "Allow terraform destroy to delete the bucket even if it has objects. Keep false outside sandboxes."
  type        = bool
  default     = false
}

variable "versioning_enabled" {
  description = "Keep old versions of objects."
  type        = bool
  default     = true
}

variable "noncurrent_version_expiration_days" {
  description = "Delete old object versions after this many days. Null keeps them forever."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Extra tags for the bucket."
  type        = map(string)
  default     = {}
}

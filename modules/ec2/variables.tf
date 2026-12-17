variable "name" {
  description = "Name used for the instance and its related resources."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

variable "vpc_id" {
  description = "VPC the instance and its security group live in."
  type        = string
}

variable "subnet_id" {
  description = "Subnet to launch the instance in."
  type        = string
}

variable "ami_id" {
  description = "AMI to use. Leave null to use the latest Amazon Linux 2023."
  type        = string
  default     = null
}

variable "associate_public_ip" {
  description = "Whether to give the instance a public IP address."
  type        = bool
  default     = true
}

variable "root_volume_size" {
  description = "Root volume size in GiB."
  type        = number
  default     = 8
}

variable "ingress_rules" {
  description = "Inbound rules for the security group. Empty by default: connect with SSM Session Manager instead of SSH."
  type = list(object({
    description = string
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = []
}

variable "user_data" {
  description = "Optional startup script."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags for resources in this module."
  type        = map(string)
  default     = {}
}

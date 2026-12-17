locals {
  name_prefix = "${var.project}-${var.environment}"
}

# Uses the default VPC for now. Swap this for a modules/network VPC when you need private subnets.
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

module "web" {
  source = "../../modules/ec2"

  name          = "${local.name_prefix}-web"
  instance_type = var.instance_type
  vpc_id        = data.aws_vpc.default.id
  subnet_id     = sort(data.aws_subnets.default.ids)[0]

  ingress_rules = length(var.ssh_allowed_cidrs) == 0 ? [] : [{
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.ssh_allowed_cidrs
  }]
}

module "assets" {
  source = "../../modules/s3"

  bucket_prefix = "${local.name_prefix}-assets-"
  force_destroy = var.bucket_force_destroy
}

resource "aws_s3_object" "hello" {
  bucket  = module.assets.bucket_id
  key     = "hello.txt"
  content = "Hello from Terraform!"
}

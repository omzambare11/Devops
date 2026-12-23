terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# The bucket, built from the reusable module in ../modules/s3
module "assets" {
  source = "../modules/s3"

  bucket_prefix = "${var.project}-${var.environment}-assets-"
  force_destroy = var.force_destroy
}

resource "aws_s3_object" "hello" {
  bucket  = module.assets.bucket_id
  key     = "hello.txt"
  content = "Hello from Terraform!"
}

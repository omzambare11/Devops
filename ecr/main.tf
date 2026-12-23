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

# The image repository, built from the reusable module in ../modules/ecr
module "repository" {
  source = "../modules/ecr"

  name         = "${var.project}-${var.environment}-${var.image_name}"
  force_delete = var.force_delete
}

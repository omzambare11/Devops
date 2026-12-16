# 1. Tell Terraform we are using AWS
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

# 2. Which city (region) to use: Mumbai
provider "aws" {
  region = "ap-south-1"
}

# 3. Create one storage folder (bucket)
resource "aws_s3_bucket" "my_bucket" {
  bucket_prefix = "om-first-bucket-" # AWS adds random letters to make the name unique
  force_destroy = true               # lets terraform destroy delete it even if it has files

  tags = {
    Name = "om-first-bucket"
  }
}

# 4. Put one small file inside it
resource "aws_s3_object" "hello" {
  bucket  = aws_s3_bucket.my_bucket.id
  key     = "hello.txt"
  content = "Hello from Terraform!"
}

# 5. After it's created, show the bucket's name
output "bucket_name" {
  value = aws_s3_bucket.my_bucket.bucket
}

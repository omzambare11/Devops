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

# 3. Find the latest Amazon Linux operating system
data "aws_ssm_parameter" "linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# 4. Rent one small computer
resource "aws_instance" "my_computer" {
  ami           = data.aws_ssm_parameter.linux.insecure_value
  instance_type = "t3.micro"

  tags = {
    Name = "om-first-server"
  }
}

# 5. After it's created, show its internet address
output "public_ip" {
  value = aws_instance.my_computer.public_ip
}

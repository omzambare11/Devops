provider "aws" {
  region = var.region

  # Added to every resource this environment creates.
  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

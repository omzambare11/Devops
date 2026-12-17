# Remote state in S3 with native locking (no DynamoDB table needed).
# The bucket name is passed at init time, after you create it with ../../bootstrap:
#   terraform init -backend-config="bucket=<state_bucket_name output from bootstrap>"
terraform {
  backend "s3" {
    key          = "prod/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}

# Devops

Terraform for AWS (EC2 + S3), split into reusable modules and one root per environment.

## Layout

```
modules/            Reusable building blocks (no provider or backend inside)
  ec2/              Instance + security group + IAM role (SSM), IMDSv2, encrypted root volume
  s3/               Bucket with public-access block, encryption, versioning, lifecycle, TLS-only policy
environments/       One root per environment, each with its own remote state
  dev/
  prod/
bootstrap/          One-time: creates the S3 bucket that stores remote state
```

## First-time setup

```powershell
# 1. Create the state bucket (once per AWS account)
cd bootstrap
terraform init
terraform apply
terraform output state_bucket_name

# 2. Deploy an environment
cd ../environments/dev
terraform init -backend-config="bucket=<state_bucket_name>"
terraform plan
terraform apply
```

## Day-to-day

- Change sizes and names in `environments/<env>/terraform.tfvars`.
- Change how a resource is built in `modules/<name>/`; every environment picks it up.
- Add a new environment by copying `environments/dev`, changing the `key` in `backend.tf`, and editing `terraform.tfvars`.
- Connect to the server without SSH: `aws ssm start-session --target <web_instance_id>`.

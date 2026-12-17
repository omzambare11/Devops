# Devops

Terraform for AWS. Each service has its own folder, and shared code lives in `modules/`.

## Layout

```
modules/        Reusable code - never run terraform here
  ec2/          Server + security group + IAM role (SSM), IMDSv2, encrypted disk
  s3/           Bucket with public-access block, encryption, versioning, TLS-only policy
ec2/            Run here to create only the server
s3/             Run here to create only the bucket
```

Each of `ec2/` and `s3/` has its own state, so changing or destroying one never touches the other.

## Create the server

```powershell
cd ec2
terraform init      # first time only
terraform plan
terraform apply
```

Connect without SSH (needs the Session Manager plugin):

```powershell
aws ssm start-session --target (terraform output -raw instance_id)
```

## Create the bucket

```powershell
cd s3
terraform init
terraform plan
terraform apply
```

## Change or remove

- Change sizes and names in `<folder>/terraform.tfvars`, then `plan` and `apply`.
- Change how a resource is built in `modules/<name>/`; every folder using it picks it up.
- Remove everything in a folder with `terraform destroy`.

State is kept locally in `terraform.tfstate` inside each folder (git-ignored). Don't delete it while resources exist.

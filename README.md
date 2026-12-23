# Devops

Terraform for AWS. Each service has its own folder, and shared code lives in `modules/`.

## Layout

```
modules/        Reusable code - never run terraform here
  ec2/          Server + security group + IAM role (SSM), IMDSv2, encrypted disk
  s3/           Bucket with public-access block, encryption, versioning, TLS-only policy
  ecr/          Private Docker image repository, scan on push, keeps last 10 images
ec2/            Run here to create only the server
s3/             Run here to create only the bucket
ecr/            Run here to create only the Docker image repository
docker/         Dockerfile and web page for the nginx image
.github/        GitHub Actions: builds and tests the nginx image
```

Each of `ec2/`, `s3/` and `ecr/` has its own state, so changing or destroying one never touches the others.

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

## Create the image repository

```powershell
cd ecr
terraform init
terraform plan
terraform apply
```

Push the nginx image from `docker/` (needs Docker; run this from `ecr/`). Tags are immutable, so use a new one each time:

```powershell
$url = terraform output -raw repository_url
$registry = $url.Split('/')[0]
cmd /c "aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin $registry"
docker build -t "${url}:v1" ../docker
docker push "${url}:v1"
```

## Build and run the nginx image

```powershell
docker build -t om-dev-nginx docker
docker run --rm -p 8088:80 om-dev-nginx
```

Open http://localhost:8088, and press Ctrl+C to stop. GitHub Actions does the same build and test when `docker/` changes. It does not push to ECR yet.

## Change or remove

- Change sizes and names in `<folder>/terraform.tfvars`, then `plan` and `apply`.
- Change how a resource is built in `modules/<name>/`; every folder using it picks it up.
- Remove everything in a folder with `terraform destroy`.

State is kept locally in `terraform.tfstate` inside each folder (git-ignored). Don't delete it while resources exist.

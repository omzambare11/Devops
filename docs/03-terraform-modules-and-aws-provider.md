# Terraform Modules and the AWS Provider

**Assignment (row 6):** Read about Terraform modules and the AWS Provider for Terraform

---

## The short version

A **provider** is the plugin that lets Terraform talk to a platform such as AWS. A **module** is a folder of Terraform code that you can reuse with different inputs. The provider supplies the building blocks; a module packages them.

> **Real-life picture:** the provider is the toolkit. A module is a flat-pack furniture kit: someone has already chosen the parts, and you only decide the size and colour.

## 1. The AWS Provider

Terraform itself knows nothing about AWS. The provider `hashicorp/aws` gives it resource types such as `aws_instance` and turns them into AWS API calls. `terraform init` downloads it from the Terraform Registry.

```mermaid
flowchart LR
    A["Terraform Core"] --> B["AWS provider plugin"] --> C["AWS API"] --> D["EC2, S3, VPC ..."]
```

### Declaring and configuring it

```hcl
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
  region = "ap-south-1"

  default_tags {
    tags = {
      Owner     = "Your Name"
      ManagedBy = "Terraform"
    }
  }
}
```

- `required_providers` says **which** plugin and version.
- `provider "aws"` says **how** to use it: Region, tags, profile.

### Version rules

| Written as | Accepts |
|---|---|
| `= 6.10.0` | Only that version |
| `>= 6.0` | 6.0 or anything newer, including 7.x |
| `~> 6.0` | 6.x, but not 7.0 |
| `~> 6.10.0` | 6.10.x, but not 6.11 |

Major versions can contain breaking changes, so do not leave the version open. The exact version chosen is stored in `.terraform.lock.hcl`. Use `terraform init -upgrade` to move to a newer allowed version.

### How it logs in to AWS

The provider looks for credentials roughly in this order:

1. Values in the `provider` block (do not put keys here)
2. Environment variables such as `AWS_ACCESS_KEY_ID`
3. Shared files created by `aws configure` or AWS SSO
4. The IAM role of the container or EC2 instance it is running on

Check which identity you are using:

```bash
aws sts get-caller-identity
```

### More than one Region

Give the second configuration an **alias**, then select it on the resource:

```hcl
provider "aws" {
  alias  = "virginia"
  region = "us-east-1"
}

resource "aws_sns_topic" "billing" {
  provider = aws.virginia
  name     = "billing-alerts"
}
```

From provider version 6, most resources also accept a `region` argument directly, so an alias is often not needed just for a different Region. An alias is still needed for a different account. Your course uses only Mumbai, so one provider block is enough.

### Resource and data source

| | `resource` | `data` |
|---|---|---|
| Purpose | Create and manage | Read something that exists |
| On destroy | Deleted | Not touched |
| Example | `aws_instance` | `aws_ami`, `aws_availability_zones` |

## 2. What is a module?

Every folder with `.tf` files is a module. The folder where you run Terraform is the **root module**. A module it calls is a **child module**.

### Why use modules?

- Write once, use for dev, staging and prod.
- Everyone gets the same safe settings.
- A long configuration becomes easier to read.
- A fix in one place reaches every user of the module.

### Structure

```text
project/
  modules/
    s3/
      main.tf         resources
      variables.tf    inputs
      outputs.tf      results given back
      versions.tf     required providers
  envs/
    dev/main.tf       calls the module with dev values
    prod/main.tf      calls the module with prod values
```

```mermaid
flowchart LR
    A["Inputs<br/>variables.tf"] --> B["Module<br/>main.tf resources"] --> C["Outputs<br/>outputs.tf"]
```

A module works like a function: variables are the parameters, resources are the body, outputs are the return values.

## 3. Writing and calling a module

**modules/s3/variables.tf**

```hcl
variable "bucket_name" {
  type        = string
  description = "Globally unique bucket name"
}

variable "versioning" {
  type        = bool
  description = "Keep old versions of objects"
  default     = false
}
```

**modules/s3/main.tf**

```hcl
resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = var.versioning ? "Enabled" : "Suspended"
  }
}
```

**modules/s3/outputs.tf**

```hcl
output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}
```

**envs/dev/main.tf**

```hcl
module "logs" {
  source      = "../../modules/s3"
  bucket_name = "yourname-dev-logs"
  versioning  = false
}

output "logs_arn" {
  value = module.logs.bucket_arn
}
```

For prod, call the same module with `yourname-prod-logs` and `versioning = true`. Run `terraform init` whenever you add a module or change its source.

> The parent cannot see inside a module. It can read only what the module declares as an **output**, using `module.<name>.<output>`.

## 4. Where modules come from

| Source | Example |
|---|---|
| Local folder | `source = "./modules/s3"` |
| Terraform Registry | `source = "terraform-aws-modules/vpc/aws"` |
| Git | `source = "git::https://github.com/org/repo.git//s3?ref=v1.2.0"` |

The `version` argument works only with registry modules. For Git, choose the version with `ref`.

### Using a popular registry module

```hcl
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = "dev-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["ap-south-1a", "ap-south-1b"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.11.0/24", "10.0.12.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true
}
```

These few lines create the VPC, four subnets, route tables, an internet gateway and one NAT gateway. The NAT gateway costs money while it exists.

> Your course calls `terraform-aws-modules` "official". It is a very widely used **community** project, not one published by AWS or HashiCorp. Read the plan before applying any outside module.

### Your own wrapper module (row 23)

Row 23 asks for a custom S3 module that uses the registry one. That means your module calls `terraform-aws-modules/s3-bucket/aws` inside it, fixes your company's rules (encryption, tags, no public access), and exposes only a few inputs. Each environment then calls **your** module.

## 5. Good habits

- Give each module one clear job.
- Do not put a `provider` block inside a reusable module. The root passes the provider in.
- Add a `description` and `type` to every variable.
- Do not hardcode names, Regions or account IDs.
- Pin module versions.
- Do not make a module that wraps a single resource and adds nothing.

## Key points to remember

- Provider = plugin that talks to AWS. Module = reusable folder of code.
- `required_providers` picks the version; `provider` configures it.
- Root module calls child modules.
- Inputs go in through variables; values come out through outputs.

## Check yourself

1. What is the difference between a provider and a module?
2. Does `~> 6.0` allow version 7.0?
3. How does the root module read a bucket ARN created inside a child module?
4. When do you need a provider alias?
5. You add a new `module` block and `plan` fails, saying the module is not installed. What did you forget?

<details>
<summary>Answers</summary>

1. A provider is a plugin that connects to a platform's API. A module is reusable Terraform code that uses providers.
2. No. It allows 6.x only.
3. The module declares an output, and the root reads `module.name.output_name`.
4. When you need a second configuration of the same provider, such as another AWS account.
5. `terraform init`.

</details>

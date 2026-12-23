# Terraform Basics

**Assignment (row 3):** Read about Terraform

---

## The short version

Terraform is an **Infrastructure as Code (IaC)** tool from HashiCorp. You describe the servers, networks and buckets you want in text files. Terraform compares those files with what already exists and makes only the changes needed.

> **Real-life picture:** your `.tf` files are the architect's drawing, the provider is the contractor who knows how to build on AWS, `plan` is the quotation, `apply` is the construction, and the state file is the register of everything built.

## 1. Why not just click in the AWS console?

| Console | Terraform |
|---|---|
| Hard to repeat exactly | Same code gives the same setup in dev and prod |
| No record of why something changed | Changes are tracked in Git and can be reviewed |
| Easy to forget a resource and keep paying | `terraform destroy` removes what it manages |
| Slow for many resources | Creates independent resources in parallel |

Terraform is **declarative**: you write the final result ("I want one bucket"), not the steps. Running it twice does not create two buckets, because the first run already reached the desired result. This is called **idempotent** behaviour.

### Similar tools

| Tool | Main use |
|---|---|
| Terraform | Create infrastructure on many clouds |
| CloudFormation | Create infrastructure on AWS only |
| Ansible | Mostly configure software inside servers |
| OpenTofu | Open-source fork of Terraform with very similar syntax |

## 2. How Terraform works

```mermaid
flowchart LR
    A[".tf files<br/>what you want"] --> B["Terraform Core<br/>compares and plans"] --> C["AWS provider<br/>calls AWS APIs"] --> D["AWS<br/>real resources"]
```

Terraform looks at three things: your **code** (wanted), the **state** (what it remembers creating) and the **real infrastructure** (what exists now). The plan is the difference.

## 3. The workflow

```mermaid
flowchart LR
    A["Write<br/>.tf files"] --> B["init<br/>download providers"] --> C["plan<br/>preview"] --> D["apply<br/>make changes"] --> E["destroy<br/>clean up"]
```

| Command | What it does |
|---|---|
| `terraform init` | Downloads providers and modules, sets up the backend. Run it first, and after changing those. |
| `terraform fmt` | Formats the code neatly |
| `terraform validate` | Checks that the code is valid, without looking at real AWS resources |
| `terraform plan` | Shows what will change. Changes nothing. |
| `terraform apply` | Shows the plan, asks for `yes`, then makes the changes |
| `terraform destroy` | Deletes everything managed by this state |
| `terraform output` | Prints output values |
| `terraform state list` | Lists the resources Terraform is tracking |

### Reading a plan

| Symbol | Meaning |
|---|---|
| `+` | Create |
| `~` | Update in place |
| `-` | Destroy |
| `-/+` | Destroy and create again |

> Always look for `-` and `-/+` before typing `yes`. Replacing a database can delete its data.

## 4. The language (HCL)

Everything is a block: a type, sometimes labels, and arguments inside.

| Block | Purpose |
|---|---|
| `terraform` | Terraform and provider version rules, backend |
| `provider` | Settings such as the AWS Region |
| `resource` | Something to **create** and manage |
| `data` | Something that already exists, to **read** |
| `variable` | Input |
| `locals` | Named value reused inside the code |
| `output` | Value to show or pass on |
| `module` | Reusable group of resources |

### A complete small example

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
      Owner = var.owner
    }
  }
}

variable "owner" {
  description = "Your name, added as a tag to every resource"
  type        = string
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
}

resource "aws_s3_bucket" "notes" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "notes" {
  bucket = aws_s3_bucket.notes.id

  versioning_configuration {
    status = "Enabled"
  }
}

output "bucket_arn" {
  value = aws_s3_bucket.notes.arn
}
```

**What to notice**

- In `resource "aws_s3_bucket" "notes"`, the first label is the **type** and the second is **your name for it** inside Terraform.
- `aws_s3_bucket.notes.id` refers to another resource. Terraform sees this and creates the bucket first. This is an **implicit dependency**.
- `default_tags` adds the Owner tag to taggable resources, which is what row 13 asks for.
- `~> 6.0` allows any 6.x version but not 7.0.

### Giving values to variables

Put them in `terraform.tfvars`:

```hcl
owner       = "Your Name"
bucket_name = "yourname-terraform-notes-2026"
```

Order of priority, lowest to highest: default value, `TF_VAR_name` environment variable, `terraform.tfvars`, `*.auto.tfvars`, then `-var` or `-var-file` on the command line.

### Creating several of something

- `count = 3` makes numbered copies: `aws_instance.web[0]`.
- `for_each` makes named copies from a map or set: `aws_subnet.this["public-1"]`. It is safer when items may be removed from the middle, because the others keep their names.

## 5. The state file

`terraform.tfstate` is a JSON file that links your code to real resource IDs. Without it, Terraform does not know what it created.

**Rules for state**

- Never edit it by hand.
- Never commit it to Git. It can contain passwords in plain text.
- In a team, keep it in a **remote backend** such as S3, with **locking** so two people cannot apply together.

```hcl
terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

`use_lockfile` locks using S3 itself. Many older tutorials use a DynamoDB table for locking; that method is now deprecated.

**Drift** means someone changed a resource outside Terraform. The next `plan` shows the difference and offers to bring it back to match the code.

## 6. Normal project files

| File | Contains | Commit to Git? |
|---|---|---|
| `main.tf` | Resources | Yes |
| `variables.tf` | Input definitions | Yes |
| `outputs.tf` | Outputs | Yes |
| `versions.tf` | Version rules | Yes |
| `.terraform.lock.hcl` | Exact provider versions used | **Yes** |
| `terraform.tfvars` | Your values | Not if it has secrets |
| `.terraform/` | Downloaded plugins | No |
| `*.tfstate` | State | No |

Terraform reads all `.tf` files in a folder together, so the file names are only for humans.

> **AWS login:** never write access keys in `.tf` files. Use `aws configure` or `aws sso login`, and Terraform will pick up those credentials.

## Key points to remember

- Declarative: describe the result, not the steps.
- `init`, `plan`, `apply`, `destroy`.
- `resource` creates; `data` reads.
- State connects code to real resources. Protect it.
- Always read the plan.

## Check yourself

1. What is the difference between `validate` and `plan`?
2. You run `apply` twice without changing anything. What happens the second time?
3. Why should the state file not be in Git?
4. What does `-/+` mean in a plan?
5. How does Terraform know to create a VPC before its subnet?

<details>
<summary>Answers</summary>

1. `validate` checks the code only. `plan` also compares it with the state and real AWS resources.
2. No changes, because the real setup already matches the code.
3. It may contain secrets, and teammates' copies would go out of sync.
4. The resource will be destroyed and created again.
5. The subnet refers to the VPC's ID, which creates an implicit dependency.

</details>

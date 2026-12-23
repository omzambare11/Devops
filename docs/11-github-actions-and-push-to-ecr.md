# GitHub Actions and Pushing an Image to ECR

**Assignment (row 26):** Read about GitHub Actions and write code to upload your Docker image to ECR

---

## The short version

**GitHub Actions** runs tasks automatically when something happens in your repository. In this assignment, every push to `main` builds your Docker image and uploads it to **Amazon ECR**.

```mermaid
flowchart LR
    A["git push"] --> B["GitHub Actions<br/>starts a runner"] --> C["Log in to AWS<br/>OIDC, no stored keys"] --> D["docker build"] --> E["docker push<br/>to ECR"]
```

> **Real-life picture:** a factory line. Raw material arrives (your code), and each station does one job in order. If one station fails, the line stops and tells you.

## 1. CI and CD

| Term | Meaning |
|---|---|
| Continuous Integration (CI) | Every change is built and tested automatically |
| Continuous Delivery | Every good change is ready to release; a person approves |
| Continuous Deployment | Every good change is released automatically |

## 2. The parts of GitHub Actions

| Part | Meaning |
|---|---|
| Workflow | The whole automation, a YAML file in `.github/workflows/` |
| Event | What starts it: `push`, `pull_request`, `schedule`, `workflow_dispatch` (manual button) |
| Job | A group of steps on one machine. Jobs run in parallel unless you add `needs`. |
| Step | One command (`run`) or one action (`uses`) |
| Action | A ready-made reusable step, such as `actions/checkout` |
| Runner | The machine that does the work, such as `ubuntu-latest` |
| Secret | A hidden value, such as a password |
| Variable | A normal setting that is not secret |

Each job starts on a **clean machine**, so the first step is nearly always `actions/checkout`, which downloads your code. YAML uses **spaces, never tabs**, and indentation matters.

### The smallest workflow

```yaml
name: Hello
on: push
jobs:
  hello:
    runs-on: ubuntu-latest
    steps:
      - run: echo "Hello from GitHub Actions"
```

## 3. How should GitHub log in to AWS?

| | Access keys in Secrets | OIDC with an IAM role |
|---|---|---|
| Stored password | Yes, long-lived | **None** |
| If leaked | Works until someone disables it | Expires, 1 hour by default |
| Recommended | No | **Yes** |

**OIDC** works like showing an ID card. GitHub gives the job a signed token saying which repository and branch it is. AWS checks it against the role's trust policy and gives temporary credentials.

```mermaid
flowchart LR
    A["Workflow<br/>asks for a token"] --> B["GitHub<br/>signs it"] --> C["AWS STS<br/>checks the trust policy"] --> D["Temporary credentials"]
```

## 4. Step 1: create the AWS side with Terraform

This creates the ECR repository, the trust with GitHub, and a role that can push only to this repository.

```hcl
terraform {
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
      Owner = "Your Name"
    }
  }
}

variable "github_subject" {
  description = "Exact OIDC subject allowed to use the role"
  type        = string
}

resource "aws_ecr_repository" "app" {
  name                 = "my-nginx"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}
```

```hcl
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [var.github_subject]
    }
  }
}

resource "aws_iam_role" "github" {
  name               = "github-actions-ecr"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

data "aws_iam_policy_document" "push" {
  statement {
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
    ]
    resources = [aws_ecr_repository.app.arn]
  }
}

resource "aws_iam_role_policy" "push" {
  name   = "push-to-ecr"
  role   = aws_iam_role.github.id
  policy = data.aws_iam_policy_document.push.json
}

output "role_arn" {
  value = aws_iam_role.github.arn
}
```

An AWS account can have only one provider for this GitHub address. If yours already has it, read it with a `data` block instead of creating it.

### Set the subject correctly

Put the value in `terraform.tfvars`. GitHub uses two formats:

| Repository | Value of `github_subject` for the main branch |
|---|---|
| Created on or before 15 July 2026 | `repo:OWNER/REPO:ref:refs/heads/main` |
| Created **after 15 July 2026**, or opted in | `repo:OWNER@OWNER_ID/REPO@REPO_ID:ref:refs/heads/main` |

> **Your repositories are probably the new type** if you made them for this course. Most online tutorials show only the old format, which then fails with "Not authorized to perform sts:AssumeRoleWithWebIdentity".

Find the two ID numbers with GitHub CLI:

```bash
gh api repos/OWNER/REPO --jq '.owner.id, .id'
```

## 5. Step 2: save the role ARN in GitHub

In the repository, open **Settings > Secrets and variables > Actions > Variables**. Create `AWS_ROLE_ARN` with the `role_arn` value Terraform printed. It is not a password, so a variable is fine.

## 6. Step 3: write the workflow

Save as `.github/workflows/push-to-ecr.yml`. Your `Dockerfile` should be in the main folder of the repository.

```yaml
name: Build and push to ECR

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  id-token: write
  contents: read

env:
  AWS_REGION: ap-south-1
  ECR_REPOSITORY: my-nginx

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - name: Get the code
        uses: actions/checkout@v7

      - name: Log in to AWS
        uses: aws-actions/configure-aws-credentials@v6
        with:
          role-to-assume: ${{ vars.AWS_ROLE_ARN }}
          aws-region: ${{ env.AWS_REGION }}

      - name: Log in to ECR
        id: ecr
        uses: aws-actions/amazon-ecr-login@v2

      - name: Build and push
        env:
          IMAGE: ${{ steps.ecr.outputs.registry }}/${{ env.ECR_REPOSITORY }}:${{ github.sha }}
        run: |
          docker build -t "$IMAGE" .
          docker push "$IMAGE"
          echo "Pushed $IMAGE" >> "$GITHUB_STEP_SUMMARY"
```

### What each part does

| Part | Why it is there |
|---|---|
| `workflow_dispatch` | Adds a **Run workflow** button |
| `id-token: write` | Lets the job ask for an OIDC token. **Without it, AWS login fails.** |
| `contents: read` | Lets the job download the code, nothing more |
| `id: ecr` | Names the step so a later step can read its result |
| `github.sha` | Uses the commit ID as the tag, so each image is traceable |
| `$GITHUB_STEP_SUMMARY` | Shows the image address on the run's page |

## 7. Step 4: run and check

1. Commit and push to `main`.
2. Open the **Actions** tab and watch each step.
3. Check that the image arrived:

```bash
aws ecr describe-images --repository-name my-nginx --region ap-south-1
```

## 8. Common errors

| Error | Fix |
|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | `github_subject` does not match: check the format, name and branch |
| `Could not load credentials` | Add `id-token: write`; check that `AWS_ROLE_ARN` exists |
| `repository does not exist` | Wrong ECR name or Region |
| `tag already exists` / immutable | The same commit was already pushed. This is expected on a re-run. |
| `failed to read dockerfile` | Dockerfile is not in the main folder |
| Workflow does not start | File is not in `.github/workflows/`, or you pushed another branch |

## 9. Good habits

- Never write AWS keys in code or in the workflow file.
- Give the role only the permissions it needs.
- Run tests before the push step.
- For stronger security, pin actions to a full commit ID instead of `@v7`.
- Add an ECR lifecycle policy so old images do not collect cost.

## Check yourself

1. What is the difference between a job and a step?
2. Why is OIDC safer than access keys?
3. What happens if you remove `id-token: write`?
4. Why use the commit ID as the image tag instead of `latest`?
5. The role trusts only `main`. Can a workflow on branch `test` use it?

<details>
<summary>Answers</summary>

1. A job runs on one machine and contains steps, which run in order.
2. No long-lived password is stored, and the credentials expire.
3. The job cannot get an OIDC token, so the AWS login fails.
4. You know exactly which code is in the image, and you can go back easily.
5. No. Its subject does not match the trust policy.

</details>

# Containers in AWS: ECR and ECS

**Assignment (row 18):** Read about containers in AWS: ECR and ECS

---

## The short version

**ECR stores** your container images. **ECS runs** them. You build an image, push it to ECR, and tell ECS how many copies to keep running.

> **Real-life picture:** ECR is the warehouse holding packed products. ECS is the shop manager who takes them out, keeps the right number on the shelf and replaces damaged ones.

```mermaid
flowchart LR
    A["Dockerfile"] --> B["Image<br/>docker build"] --> C["ECR<br/>stores it"] --> D["ECS<br/>runs it"] --> E["User<br/>through an ALB"]
```

## 1. Amazon ECR (Elastic Container Registry)

ECR is a private, managed store for images, similar to Docker Hub but controlled by AWS IAM.

| Word | Meaning |
|---|---|
| Registry | Your account's image store, one per Region |
| Repository | A folder for one application's images |
| Tag | A label for a version, such as `v1.2` or a Git commit ID |
| Digest | A unique fingerprint (`sha256:...`) that never changes |

**An image address**

```text
123456789012.dkr.ecr.ap-south-1.amazonaws.com/books-api:v1
\__________/         \________/               \_______/ \_/
 account ID            Region                 repository tag
```

### Push an image

```bash
aws ecr create-repository --repository-name books-api --region ap-south-1

aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.ap-south-1.amazonaws.com

docker build -t books-api:v1 .

docker tag books-api:v1 123456789012.dkr.ecr.ap-south-1.amazonaws.com/books-api:v1

docker push 123456789012.dkr.ecr.ap-south-1.amazonaws.com/books-api:v1
```

Replace `123456789012` with your account ID. The login lasts **12 hours**. Run these in Git Bash or Command Prompt; older Windows PowerShell can break the password when it is piped to `docker login`.

### Useful features

- **Scan on push** looks for known security problems in the image.
- **Lifecycle policy** deletes old images, for example keep only the last 10.
- **Immutable tags** stop anyone from replacing `v1` with different content.

> Avoid depending on the tag `latest`. You cannot tell which version is running, and going back is harder.

## 2. Amazon ECS (Elastic Container Service)

ECS is an **orchestrator**: it starts containers, keeps them running, replaces failed ones and scales them.

| Part | Meaning | Restaurant example |
|---|---|---|
| Cluster | A logical group where things run | The restaurant |
| Task definition | The recipe: image, CPU, memory, ports, variables, roles | The recipe card |
| Task | One running copy of the recipe | One prepared dish |
| Service | Keeps the wanted number of tasks running | The manager who keeps 3 dishes ready |

```mermaid
flowchart TB
    subgraph CL["ECS cluster"]
        subgraph SV["Service: books-api, wanted tasks = 2"]
            T1["<b>Task 1</b> (AZ a)<br/>books-api:v1, port 8080"]
            T2["<b>Task 2</b> (AZ b)<br/>books-api:v1, port 8080"]
        end
    end
```

If one task stops, the service starts another.

**Task or service?** Use a service for something that must always run, such as an API. Run a single task for a job that finishes, such as a nightly report.

### A small task definition

```json
{
  "family": "books-api",
  "requiresCompatibilities": ["FARGATE"],
  "networkMode": "awsvpc",
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::123456789012:role/ecsTaskExecutionRole",
  "containerDefinitions": [{
    "name": "books-api",
    "image": "123456789012.dkr.ecr.ap-south-1.amazonaws.com/books-api:v1",
    "portMappings": [{ "containerPort": 8080 }],
    "essential": true
  }]
}
```

`cpu: 256` means 0.25 vCPU, and `memory: 512` means 512 MB.

## 3. Where do the containers run?

| Option | Who manages the servers? | Good for |
|---|---|---|
| **Fargate** | AWS. You see no servers. | Starting out, small teams, changing load |
| **EC2** | You choose, patch and scale them | Full control, steady heavy load |
| **ECS Managed Instances** | AWS manages EC2 instances for you | Special hardware such as GPU, with less work |
| **ECS Anywhere** | You, in your own data centre | On-premises servers |

For your practice project, **Fargate** is the simplest choice. It charges for CPU and memory while tasks run, so set the wanted count to 0 or delete the service when finished.

## 4. Two roles people mix up

| | Task execution role | Task role |
|---|---|---|
| Used by | ECS itself | Your application code |
| Needed for | Pulling the image from ECR, sending logs to CloudWatch | Calling S3, DynamoDB and so on |

If the image cannot be pulled, check the **execution role**. If your app gets "Access Denied" from S3, check the **task role**.

## 5. A production-style setup

```mermaid
flowchart LR
    A["User"] --> B["ALB<br/>public subnets"] --> C["ECS tasks<br/>private subnets"] --> D["RDS<br/>private subnets"]
```

- Tasks run in private subnets across two AZs.
- The task's security group allows traffic only from the ALB.
- Private tasks need a path to ECR: a NAT gateway, or VPC endpoints (`ecr.api`, `ecr.dkr` and the S3 gateway endpoint; add `logs` for CloudWatch).
- Service Auto Scaling changes the number of tasks based on CPU, memory or requests.

### How a new version is released

A **rolling update** starts new tasks, waits until they are healthy, then stops the old ones, so users see no downtime. Turn on the **deployment circuit breaker** with rollback to return to the old version if the new one fails.

## 6. ECS and EKS

| | ECS | EKS |
|---|---|---|
| Based on | AWS's own system | Kubernetes |
| Learning | Easier | Harder |
| Moving to another cloud | Harder | Easier |
| Control plane fee | None | Hourly charge per cluster |

## 7. Common problems

| Message | Likely cause |
|---|---|
| `CannotPullContainerError` | Wrong image address, missing permission, or no network path to ECR |
| Task keeps stopping | App crashed: read the CloudWatch logs and the stopped reason |
| `exec format error` | Image built for a different processor (ARM or x86) |
| Unhealthy in target group | Wrong port or health check path, or security group blocks the ALB |

## Check yourself

1. What is the difference between ECR and ECS?
2. What is the difference between a task definition and a task?
3. A service wants 3 tasks and one crashes. What happens?
4. Your container cannot read from S3. Which role do you check?
5. Which option needs no server management?

<details>
<summary>Answers</summary>

1. ECR stores images. ECS runs containers from them.
2. The definition is the recipe; the task is a running copy.
3. The service starts a new one to return to 3.
4. The task role.
5. Fargate.

</details>

# Containers and Serverless Computing

**Assignment (row 12):** Classroom discussion: what are containers, and what is serverless computing?

---

## The short version

A **container** packages an application with everything it needs, so it runs the same way everywhere. **Serverless** means you run code or services without managing any server: the provider does it, and you pay for use. They answer different questions. A container is about **how you package** an app; serverless is about **who manages the servers**. You can use both together.

## 1. What is a container?

**The problem:** "It works on my laptop but not on the server." The versions of libraries, runtime or settings differ.

**The solution:** put the code, runtime, libraries and settings in one package.

> **Real-life picture:** a shipping container. The same box moves by truck, train or ship, and nobody needs to know what is inside. A lunch tiffin works too: everything you need travels together.

| Word | Meaning |
|---|---|
| Dockerfile | Text file with the steps to build an image |
| Image | Read-only package made from the Dockerfile |
| Container | A running copy of an image |
| Registry | Store for images: Docker Hub, Amazon ECR |

```mermaid
flowchart LR
    A["Dockerfile"] --> B["Image<br/>docker build"] --> C["Registry<br/>docker push"] --> D["Container<br/>docker run"]
```

### A small example

```dockerfile
FROM nginx:alpine
COPY index.html /usr/share/nginx/html/index.html
EXPOSE 80
```

```bash
docker build -t my-site .
docker run -d -p 8080:80 my-site
```

Open `http://localhost:8080`. In `8080:80`, the first number is your laptop's port and the second is the container's port.

### Container and virtual machine

| | Virtual machine | Container |
|---|---|---|
| Includes | A full guest operating system | App and libraries only |
| Kernel | Its own | Shares the host's |
| Size | Usually GBs | Usually MBs |
| Start | Minutes | Seconds or less |
| Isolation | Stronger | Good, but the kernel is shared |

Data written inside a container is lost when the container is removed. Keep important data in a **volume** or a database.

**Orchestration:** when you have many containers, a tool must start, restart, scale and connect them. Examples are Kubernetes and Amazon ECS.

## 2. What is serverless computing?

Servers still exist. **You** just do not create, patch or scale them.

> **Real-life picture:** owning a car, compared with taking a cab. With a cab you pay per trip and never think about servicing or parking.

**Four signs of serverless**

1. No servers for you to manage.
2. It scales automatically with demand.
3. You pay for what you use, often nothing when idle.
4. High availability is built in.

### AWS Lambda

Lambda runs a **function** when an **event** happens.

```mermaid
flowchart LR
    A["Photo uploaded to S3<br/>event"] --> B["Lambda function<br/>makes a thumbnail"] --> C["S3<br/>saves result"]
```

| Lambda limit | Value |
|---|---|
| Longest run | 30 minutes for a normal function (older notes say 15) |
| Memory | 128 MB to 10,240 MB |
| Billing | Number of requests and running time |

**Cold start:** after a quiet period, the first request can be slower because AWS must prepare the environment.

**Other serverless services:** DynamoDB, S3, SQS, SNS, API Gateway, and **Fargate** for containers.

## 3. Containers or Lambda?

| | Containers (ECS) | Lambda |
|---|---|---|
| You provide | An image | Code, or an image |
| Runs | All the time, if needed | Only when triggered |
| Time limit | None | 30 minutes for a normal function |
| Scaling | By rules you set | Automatic per request |
| Cost when idle | You pay while tasks run | Nothing for requests |
| Control | More | Less |
| Best for | APIs with steady traffic, long jobs | Events, short tasks, uneven traffic |

### Where they meet: AWS Fargate

Fargate runs containers **without EC2 servers**. You give it an image, CPU and memory. So a container on Fargate is both a container and serverless.

## 4. Points for the classroom discussion

- **Containers in one line:** a lightweight package that runs an app the same way everywhere.
- **Serverless in one line:** run code without managing servers and pay for use.
- **Common misunderstanding:** serverless does not mean there are no servers.
- **Good question to raise:** if traffic is steady all day, is Lambda still cheaper? Often not; compare the cost.
- **Trade-off:** serverless means less work but less control, and more dependence on one cloud provider.
- **Real example:** the Books API can run in a container on ECS, while a small Lambda function resizes book cover images.

## Check yourself

1. What is the difference between an image and a container?
2. Why does a container start faster than a virtual machine?
3. Does serverless mean there are no servers?
4. A job takes 40 minutes. Is a normal Lambda function suitable?
5. Is Fargate containers or serverless?

<details>
<summary>Answers</summary>

1. An image is the read-only package. A container is a running copy of it.
2. It shares the host's kernel and does not start a full operating system.
3. No. The provider manages them.
4. No. The limit is 30 minutes. Use a container on ECS.
5. Both. It runs containers without servers for you to manage.

</details>

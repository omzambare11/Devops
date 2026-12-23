# AWS Core Services (11 Dec topics)

**Assignment (row 7):** Read about Free Tier, Cost Calculator, public/private/Elastic IP, KMS and CMK keys, EBS types, EC2 types, AMI and user data, S3 and gateway endpoints, DynamoDB, ALB

---

## How these topics fit together

```mermaid
flowchart LR
    U["User"] --> ALB["ALB<br/>shares traffic"] --> EC2["EC2<br/>built from an AMI"] --> DDB["DynamoDB<br/>stores data"]
    EC2 --> EBS["EBS<br/>its disk"] --> KMS["KMS<br/>encrypts it"]
    EC2 --> GW["Gateway endpoint<br/>private path"] --> S3["S3<br/>stores files"]
```

You can study this in three sittings: **A. Cost and IP addresses**, **B. Servers and disks**, **C. Security, storage and traffic**.

## A1. AWS Free Tier

The Free Tier changed on **15 July 2025**. Many tutorials still describe the old "12 months free" plan, which applies only to accounts created before that date.

**New accounts now get:** USD 100 in credits at sign-up, plus up to USD 100 more for completing set activities.

| | Free plan | Paid plan |
|---|---|---|
| Charges | None while on the plan | You pay for use beyond your credits |
| Ends | After 6 months, or when credits finish, whichever is first | Does not end |
| At the end | Account closes. You have 90 days to upgrade before data is deleted. | Nothing closes |
| Services | Selected services | All services |

Both plans include **Always Free** offers with monthly limits, for example 1 million Lambda requests and 25 GB of DynamoDB storage.

> **Protect yourself from a surprise bill:** create a budget alert in **Billing > Budgets**, and delete these after practice: NAT gateways, load balancers, RDS databases, unattached EBS volumes and Elastic IPs.

## A2. AWS Pricing Calculator

The free website `calculator.aws` estimates a monthly cost **before** you build. No AWS account is needed.

1. Choose **Create estimate** and pick the Region (Mumbai).
2. Add a service, such as EC2, and enter the size, hours and storage.
3. Add the other services, including data transfer.
4. Read the monthly and yearly total, then share the link.

| Tool | Answers |
|---|---|
| Pricing Calculator | What **will** it cost? |
| Cost Explorer | What **did** it cost? |
| AWS Budgets | **Warn me** when it reaches a limit |

## A3. Private, public and Elastic IP

| | Private IP | Public IP | Elastic IP |
|---|---|---|---|
| Reachable from internet | No | Yes | Yes |
| After stop and start | Stays the same | **Changes** | Stays the same |
| Belongs to | Your subnet range | AWS's pool | Your account until you release it |
| Cost | Free | Charged per hour | Charged per hour, **even when unused** |
| Use | Traffic inside the VPC | Short-lived servers | A server that needs a fixed address |

Every public IPv4 address costs USD 0.005 an hour, about USD 3.6 a month. A **reboot** keeps the public IP; a **stop and start** changes it.

> In real projects, users reach a load balancer through a domain name, so app servers need only private IPs.

## B1. EC2 instance types

**EC2** gives you virtual servers called instances. The name tells you what you are getting. Take `m7g.large`:

| Part | Meaning |
|---|---|
| `m` | Family: general purpose |
| `7` | Generation: higher is newer |
| `g` | Processor or feature: `g` Graviton (ARM), `i` Intel, `a` AMD, `d` local disk, `n` more network |
| `large` | Size: CPU and memory |

| Family | Best for | Examples |
|---|---|---|
| General purpose | Websites, small apps, dev servers | T, M |
| Compute optimised | Heavy processing, video encoding, game servers | C |
| Memory optimised | Large databases, in-memory caches | R, X |
| Storage optimised | Very high local disk speed | I, D |
| Accelerated | Machine learning, graphics (GPU) | P, G |

**T types are burstable.** They earn CPU credits while quiet and spend them during busy periods. They suit light work, not constant high CPU.

### Ways to pay

| Option | Idea | Good for |
|---|---|---|
| On-Demand | Pay as you use, no commitment | Practice, unpredictable load |
| Savings Plans or Reserved | Commit for 1 or 3 years, lower price | Steady production load |
| Spot | Up to 90% cheaper, AWS can take it back with 2 minutes' notice | Batch jobs that can restart |
| Dedicated Host | A physical server only for you | Licence or compliance rules |

## B2. EBS volume types

**EBS** is a network disk attached to an EC2 instance. It keeps data when the instance stops. A standard volume lives in **one AZ** and attaches to instances in that same AZ.

**Two words to know:** **IOPS** is how many small reads and writes per second (important for databases). **Throughput** is how many MB per second (important for large files).

| Type | Kind | Max IOPS | Max throughput | Size | Use |
|---|---|---|---|---|---|
| `gp3` | SSD | 80,000 | 2,000 MiB/s | 1 GiB to 64 TiB | **Default choice** |
| `gp2` | SSD | 16,000 | 250 MiB/s | 1 GiB to 16 TiB | Older; prefer gp3 |
| `io2` | SSD | 256,000 | 4,000 MiB/s | 4 GiB to 64 TiB | Critical databases |
| `io1` | SSD | 64,000 | 1,000 MiB/s | 4 GiB to 16 TiB | Older; prefer io2 |
| `st1` | HDD | 500 | 500 MiB/s | 125 GiB to 16 TiB | Big data, logs |
| `sc1` | HDD | 250 | 250 MiB/s | 125 GiB to 16 TiB | Rarely used data, lowest cost |

- `gp3` includes 3,000 IOPS and 125 MiB/s at any size. You can buy more without increasing the size. In `gp2`, speed depends on size.
- HDD types **cannot** be boot disks.
- A **snapshot** is a backup of a volume. After the first, only changed blocks are saved. Use one to copy a disk to another AZ or Region.
- **New options:** `gp3a` and `io2a` charge only for storage you actually use, and gp3 and io2 can also be created as multi-AZ volumes.

> **Instance store** is different: a disk physically inside the host. It is very fast, but its data is **lost when the instance stops or terminates**.

## B3. AMI and user data

An **AMI (Amazon Machine Image)** is the template used to start an instance: operating system, installed software and disk layout.

- Sources: AWS (Amazon Linux, Ubuntu, Windows), Marketplace, or your own.
- An AMI belongs to **one Region**. Copy it to use it elsewhere, and its ID will be different there.
- A custom AMI with everything installed is called a **golden AMI**.

**User data** is a script that runs as root when the instance starts for the **first time**.

```bash
#!/bin/bash
dnf update -y
dnf install -y nginx
systemctl enable --now nginx
echo "<h1>Hello from $(hostname)</h1>" > /usr/share/nginx/html/index.html
```

| | AMI | User data |
|---|---|---|
| Prepared | Before launch | During first boot |
| Start time | Faster | Slower, because it installs things |
| To change it | Build a new AMI | Edit the script |
| Use for | Heavy, common software | Small, per-server settings |

If a script fails, read `/var/log/cloud-init-output.log` on the server. Do not put passwords in user data; anyone who can log in to the instance can read it. The limit is 16 KB.

## C1. KMS and CMK keys

**AWS KMS (Key Management Service)** creates and protects encryption keys. Services such as S3, EBS and RDS use it to encrypt data.

> **About the word CMK:** it first stood for "customer master key". AWS now says **KMS key**. Today people usually say CMK to mean a **customer managed key**, the type you create yourself.

| | Customer managed key | AWS managed key | AWS owned key |
|---|---|---|---|
| Created by | You | An AWS service, in your account | AWS, in its own account |
| Key policy | You control it | View only | Not visible |
| Rotation | Optional | Every year, automatic | AWS decides |
| Monthly fee | Yes, about USD 1 | No | No |
| Example | `alias/my-app-key` | `aws/ebs` | Used silently by services |

Choose a customer managed key when you must control **who can decrypt**, share encrypted data with another account, or disable the key.

### Envelope encryption

KMS directly encrypts only up to 4 KB, so large data uses two keys:

```mermaid
flowchart LR
    A["KMS key<br/>never leaves KMS unencrypted"] --> B["Data key<br/>encrypted by the KMS key"] --> C["Your file<br/>encrypted by the data key"]
```

To read the file, the service asks KMS to decrypt the small data key, then uses it to decrypt the file. KMS checks permission at that moment, and CloudTrail records the request.

> A deleted key makes its data **unreadable forever**. That is why KMS enforces a waiting period of 7 to 30 days. Disable a key first if you are unsure.

## C2. S3 and gateway endpoints

**S3** stores files as **objects** inside **buckets**. Bucket names are normally unique across all AWS accounts. It has no fixed total size limit and is designed for 99.999999999% (11 nines) durability. New buckets block public access, and new objects are encrypted by default.

### The problem a gateway endpoint solves

S3 has public addresses. A private server would normally need a NAT gateway to reach it, which costs money for every GB.

```mermaid
flowchart LR
    A["Without: private EC2"] --> B["NAT gateway<br/>paid per GB"] --> C["Internet gateway"] --> D["S3"]
    E["With: private EC2"] --> F["Gateway endpoint<br/>no charge"] --> G["S3"]
```

A **gateway endpoint** adds a route to the chosen route tables, so S3 traffic goes privately with no NAT gateway.

| | Gateway endpoint | Interface endpoint |
|---|---|---|
| Works with | **Only S3 and DynamoDB** | Most AWS services |
| How | Route table entry | Network interface with a private IP |
| Cost | Free | Per hour and per GB |
| From office network or a peered VPC | No | Yes |
| Security group | No | Yes |

You can attach an **endpoint policy** to limit which buckets it reaches. A **bucket policy** can go the other way and allow only your endpoint using `aws:SourceVpce`. That is row 20.

## C3. DynamoDB

**DynamoDB** is a serverless **NoSQL** key-value and document database. There is no server to manage, it answers in single-digit milliseconds, and it copies data across three AZs.

| Word | Meaning | Example |
|---|---|---|
| Table | Collection of items | `tf-users` |
| Item | One record, up to 400 KB | One user |
| Attribute | One field | `email` |
| Partition key | Required. Decides where the item is stored. | `user_id` |
| Sort key | Optional. Orders items that share a partition key. | `order_date` |

Items in one table can have different attributes; only the key is fixed. Use a partition key with many different values, such as user ID, so the load is spread evenly.

| | On-demand | Provisioned |
|---|---|---|
| Terraform value | `PAY_PER_REQUEST` | `PROVISIONED` |
| You pay for | Each read and write | Capacity you reserve per second |
| Good for | New or unpredictable traffic | Steady, known traffic |

- **Query** finds items by partition key: fast and cheap.
- **Scan** reads the whole table: slow and expensive on large tables.
- A **global secondary index (GSI)** lets you query by another attribute.

| Choose DynamoDB when | Choose RDS (SQL) when |
|---|---|
| You know your lookups in advance | You need flexible queries and reports |
| Simple key lookups at huge scale | Tables are joined together |
| Data shape varies | Data is structured and related |

Row 22 uses this: a table `tf-users` with billing mode `PAY_PER_REQUEST`.

## C4. Application Load Balancer (ALB)

An **ALB** receives web requests and shares them between healthy servers. It works at **layer 7**, so it understands HTTP: paths, host names and headers.

```mermaid
flowchart LR
    A["User"] --> B["Listener<br/>port 443"] --> C["Rule<br/>if path is /api/*"] --> D["Target group<br/>healthy servers"] --> E["EC2 or container"]
```

| Part | Job |
|---|---|
| Listener | Waits on a port, such as 80 or 443 |
| Rule | Decides where the request goes |
| Target group | The servers, containers, IPs or Lambda that receive it |
| Health check | Calls a path such as `/health`; failed targets stop receiving traffic |

**Routing examples:** `/api/*` to the API servers, `/images/*` to the image servers, `shop.example.com` to the shop.

- An ALB needs subnets in **at least two AZs**. An internet-facing one uses public subnets.
- Attach an ACM certificate to handle HTTPS at the ALB.
- **Safe pattern:** the ALB security group allows 443 from everyone, and the server's security group allows traffic **only from the ALB's security group**.

| Load balancer | Layer | Use |
|---|---|---|
| ALB | 7 (HTTP, HTTPS) | Websites, APIs, containers |
| NLB | 4 (TCP, UDP) | Extreme speed, fixed IPs |
| GWLB | 3 | Firewall appliances |

**Common errors:** `502` means the target sent a bad response or refused the connection. `503` usually means no targets are registered. `504` means the target was too slow.

## Key points to remember

- New accounts get credits, not 12 months free. Set a budget alert.
- Public IP changes after stop and start; Elastic IP does not.
- `gp3` is the normal disk choice.
- AMI is prepared before launch; user data runs at first boot.
- CMK usually means a customer managed KMS key.
- Gateway endpoints are free and work only with S3 and DynamoDB.
- ALB is layer 7 and needs two AZs.

## Check yourself

1. Your server's address changed after you stopped and started it. How do you prevent this?
2. What do `c`, `7` and `g` mean in `c7g.large`?
3. Can you attach a standard EBS volume in `ap-south-1a` to a server in `ap-south-1b`?
4. A private server uploads 500 GB a day to S3 through NAT. How do you cut the cost?
5. When would you pick a customer managed key over an AWS managed key?
6. What is the difference between Query and Scan?
7. The ALB returns 503. What do you check first?

<details>
<summary>Answers</summary>

1. Use an Elastic IP, or put the server behind a load balancer with a domain name.
2. Compute optimised, 7th generation, Graviton (ARM) processor.
3. No. Take a snapshot and create a new volume from it in `ap-south-1b`.
4. Add an S3 gateway endpoint to the private route table.
5. When you need to control the key policy, share across accounts, or disable the key yourself.
6. Query reads only items with a given partition key. Scan reads the whole table.
7. Whether the target group has any registered targets.

</details>

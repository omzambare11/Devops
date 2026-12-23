# AWS Services (14 Dec topics)

**Assignment (row 8):** Read about Auto Scaling, S3 lifecycle, CloudWatch, ACM, RDS, ElastiCache, CloudFront, WAF, SQS, SNS

---

## How these topics fit together

```mermaid
flowchart LR
    A["User"] --> B["CloudFront<br/>with WAF and ACM"] --> C["ALB"] --> D["EC2 Auto Scaling"] --> E["ElastiCache<br/>checked first"] --> F["RDS<br/>main database"]
```

```mermaid
flowchart LR
    A["App<br/>order placed"] --> B["SNS<br/>announce"] --> C["SQS<br/>wait in line"] --> D["Worker<br/>send email"]
```

CloudWatch watches all of it, and S3 lifecycle rules keep storage costs down. Study in three sittings: **A. Scaling and messages**, **B. Data**, **C. Delivery and security**.

## A1. EC2 Auto Scaling

Auto Scaling adds servers when load rises, removes them when it falls, and replaces broken ones.

> **Real-life picture:** a supermarket opens more billing counters when queues grow and closes them when the shop is quiet.

| Part | Job |
|---|---|
| Launch template | The recipe: AMI, instance type, security group, user data |
| Auto Scaling group (ASG) | The group of servers and the subnets they use |
| Minimum, desired, maximum | For example 2, 2, 6: never below 2, normally 2, never above 6 |
| Scaling policy | When to change the desired number |

| Policy | How it works |
|---|---|
| **Target tracking** | Keep a metric near a value, such as CPU at 50%. AWS recommends this first. |
| Step scaling | Bigger problem, bigger step: +1 at 60%, +3 at 80% |
| Simple scaling | One change, then a waiting period |
| Scheduled | At a known time, such as 9 am on weekdays |
| Predictive | Uses past patterns to prepare early |

- Spread the ASG over at least two AZs.
- Turn on **ELB health checks** so a server whose app has failed is replaced, not just one whose hardware failed.
- Servers can disappear at any time, so do not keep user sessions or files on them. This is called being **stateless**.
- **Horizontal scaling** adds more servers. **Vertical scaling** uses a bigger server.

## A2. CloudWatch

CloudWatch is the monitoring service of AWS.

| Part | What it does | Example |
|---|---|---|
| Metrics | Numbers over time | CPU 72% |
| Logs | Text from apps and services | Error messages |
| Alarms | Act when a metric crosses a limit | CPU above 80% for 5 minutes |
| Dashboards | Graphs on one page | Team overview |

```mermaid
flowchart LR
    A["Metric<br/>CPU above 80%"] --> B["Alarm<br/>state: ALARM"] --> C["Action<br/>SNS email or scale out"]
```

- Alarm states: `OK`, `ALARM`, `INSUFFICIENT_DATA`.
- EC2 sends metrics every 5 minutes by default, or every 1 minute with paid detailed monitoring.
- **Memory and disk-space use are not included by default.** Install the CloudWatch agent on the server to get them.
- Log groups keep data **forever** unless you set a retention period, so set one.

> **CloudWatch or CloudTrail?** CloudWatch answers "how is it performing?" CloudTrail answers "who did what?"

## A3. SQS (Simple Queue Service)

SQS holds messages until another program is ready to process them. The sender does not wait for the receiver. This is called **decoupling**.

> **Real-life picture:** a restaurant's order slips. The waiter puts a slip on the rail and serves the next table; the kitchen takes slips when it is free.

**Life of a message**

1. The producer sends it to the queue.
2. A consumer receives it, and the message is **hidden** for the visibility timeout (30 seconds by default).
3. The consumer finishes and **deletes** it.
4. If it crashes instead, the message appears again and someone retries.

| | Standard queue | FIFO queue |
|---|---|---|
| Order | Best effort | Strict, within a message group |
| Duplicates | Possible | Removed within a 5-minute window |
| Speed | Nearly unlimited | Lower limits, with a high-throughput mode |
| Name | Any | Must end in `.fifo` |
| Use | Emails, image processing | Bank transactions, stock updates |

| Setting | Value |
|---|---|
| Maximum message size | 1 MiB (older notes say 256 KB) |
| How long messages are kept | 4 days by default, up to 14 days |
| Visibility timeout | Up to 12 hours |
| Long polling | Wait up to 20 seconds; cuts empty requests and cost |

A **dead-letter queue (DLQ)** collects messages that failed several times so you can inspect them. Because a standard queue can deliver twice, make processing **idempotent**: handling the same message again must cause no harm.

## A4. SNS (Simple Notification Service)

SNS sends one message to **many** receivers at once. This is **publish and subscribe**: a publisher sends to a **topic**, and every subscriber gets a copy.

Subscribers can be SQS queues, Lambda functions, HTTPS addresses, email, SMS or mobile push.

| | SQS | SNS |
|---|---|---|
| Model | Queue: consumers pull | Topic: SNS pushes |
| Receivers | Each message is handled by one consumer | Every subscriber gets a copy |
| Stores messages | Yes, up to 14 days | No, it delivers and retries |
| Think of | A to-do list | An announcement |

### Fan-out: using both

```mermaid
flowchart LR
    A["Order placed"] --> B["SNS topic"] --> C["Email queue, Billing queue, Stock queue<br/>each SQS queue gets a copy"] --> D["Separate workers"]
```

If the billing worker is down, its messages wait safely in its own queue while the others continue.

## B1. RDS (Relational Database Service)

RDS runs SQL databases for you. AWS handles installation, patching, backups and failover. You handle tables, queries and access.

**Engines:** PostgreSQL, MySQL, MariaDB, SQL Server, Oracle, Db2. Amazon **Aurora** is AWS's own engine, compatible with MySQL and PostgreSQL.

| | Multi-AZ (one standby) | Read replica |
|---|---|---|
| Purpose | **Stay available** if an AZ fails | **More read speed** |
| Copying | Synchronous | Asynchronous, may be slightly behind |
| Can you read from it? | No | Yes |
| Failover | Automatic, same address | You promote it yourself |
| Region | Same Region | Same or another Region |

A newer option, the Multi-AZ DB **cluster**, has two standbys that can also be read.

- **Automated backups** are kept up to 35 days and allow restoring to a chosen time. The restore creates a **new** database.
- **Manual snapshots** stay until you delete them.
- Put the database in private subnets, with public access off, and allow its port (PostgreSQL 5432, MySQL 3306) only from the app's security group.
- Turn encryption on when you create it. An unencrypted database cannot simply be switched to encrypted; you must copy a snapshot and restore it.

## B2. ElastiCache

ElastiCache keeps frequently used data in **memory**, so the app does not ask the database every time. It answers in under a millisecond to a few milliseconds.

| | Valkey / Redis OSS | Memcached |
|---|---|---|
| Data types | Strings, lists, sets, sorted sets, hashes | Simple key and value |
| Replicas and failover | Yes | Not for node-based clusters |
| Backup | Yes | Serverless only |
| Use | Sessions, leaderboards, most new projects | Very simple caching |

Valkey is an open-source fork of Redis and costs less than Redis OSS on ElastiCache.

**Cache-aside, the common pattern**

1. The app looks in the cache.
2. **Hit:** the data is there, so return it.
3. **Miss:** read the database, save a copy in the cache with an expiry time (**TTL**), then return it.

**Write-through** updates the cache whenever the database is updated. Data stays fresh, but each write does more work.

> A cache can lose its data at any time. Keep the real copy in the database. Row 15 and 16 have their own notes: [06](06-elasticache-in-process-or-out-of-process.md) and [07](07-elasticache-global-datastore.md).

## B3. S3 lifecycle

A lifecycle rule moves or deletes objects automatically by age, so old files cost less.

| Storage class | For data used | Minimum days charged | Retrieval |
|---|---|---|---|
| Standard | Often | None | Instant |
| Intelligent-Tiering | Unknown pattern | None | Instant for the default tiers |
| Standard-IA | About once a month | 30 | Instant, fee per GB |
| One Zone-IA | Rarely, and can be recreated | 30 | Instant, single AZ |
| Glacier Instant Retrieval | About once a quarter | 90 | Instant, fee per GB |
| Glacier Flexible Retrieval | About once a year | 90 | Minutes to hours |
| Glacier Deep Archive | Less than once a year | 180 | Hours, cheapest |

**Example rule for logs**

```mermaid
flowchart LR
    A["Day 0<br/>Standard"] --> B["Day 30<br/>Standard-IA"] --> C["Day 90<br/>Glacier Flexible"] --> D["Day 365<br/>Delete"]
```

```hcl
resource "aws_s3_bucket_lifecycle_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id

  rule {
    id     = "archive-logs"
    status = "Enabled"

    filter {
      prefix = "logs/"
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    expiration {
      days = 365
    }
  }
}
```

- **Transition** moves an object. **Expiration** deletes it.
- Objects move **down** to colder classes, not back up to Standard by a rule.
- Objects under 128 KB are not moved by default, because the request fee can be more than the saving.
- With versioning on, add rules for **old versions** too, or they keep costing money.
- Also delete incomplete multipart uploads after about 7 days.

## C1. CloudFront

CloudFront is a **content delivery network (CDN)**. It keeps copies of your content at edge locations near users.

```mermaid
flowchart LR
    A["User in Pune"] --> B["Nearest edge location<br/>copy found: fast"] --> C["Origin<br/>S3 or ALB, only when needed"]
```

| Term | Meaning |
|---|---|
| Distribution | Your CloudFront setup, with an address like `d123.cloudfront.net` |
| Origin | Where the real content is: S3, ALB or any web server |
| Cache behaviour | Rules by path, such as `/images/*` |
| TTL | How long a copy stays at the edge |
| Invalidation | Remove a copy before its TTL ends |

- **Origin access control (OAC)** keeps the S3 bucket private, so files are reachable only through CloudFront.
- For new releases, a new file name such as `app.v2.js` is better than frequent invalidations.
- Do not cache personal pages, such as a user's account page, for everyone.

## C2. ACM (AWS Certificate Manager)

ACM provides the SSL/TLS certificates needed for **HTTPS**. HTTPS encrypts traffic and proves the site is really yours.

- Standard public certificates used with ALB, CloudFront and API Gateway are **free**.
- You must prove you own the domain. **DNS validation** is best: add one CNAME record, and ACM can renew automatically while it stays there. Email validation needs a person each time.
- New public certificates last **198 days**, reduced from 395 in February 2026. This makes automatic renewal even more important.
- A standard free certificate cannot be installed directly on an EC2 server. An **exportable** certificate can, but it is paid.

> **Common mistake:** a certificate for CloudFront must be in **us-east-1 (N. Virginia)**. A certificate for an ALB must be in the **same Region as the ALB**.

## C3. AWS WAF (Web Application Firewall)

WAF checks web requests and blocks harmful ones. A security group sees only IP and port; WAF reads the **request itself**.

| Attack | What the attacker does |
|---|---|
| SQL injection | Puts database commands in a form field |
| Cross-site scripting (XSS) | Puts a script in a page other users will open |
| Bots and floods | Sends thousands of requests, such as password guesses |

- A **web ACL** (now also called a protection pack) is a list of rules attached to CloudFront, an ALB, API Gateway and some other services. It does not attach directly to EC2.
- Rules run in **priority order**, lowest number first.
- Actions: `Allow`, `Block`, `Count`, `CAPTCHA`, `Challenge`.
- **Managed rule groups** are ready-made rules maintained by AWS.
- A **rate-based rule** blocks an IP that sends too many requests.

> Start new rules in `Count` mode. Check the logs to see what they would block, then change to `Block`.

## Which service do I need?

| Problem | Service |
|---|---|
| Traffic rises every evening | Auto Scaling |
| Tell me when CPU is high | CloudWatch alarm with SNS |
| Slow work makes users wait | SQS |
| One event, many systems | SNS |
| SQL database without managing servers | RDS |
| Same data read again and again | ElastiCache |
| Old files cost too much | S3 lifecycle |
| Users far away see slow pages | CloudFront |
| Need HTTPS | ACM |
| Block SQL injection | WAF |

## Check yourself

1. An ASG has minimum 2, desired 3, maximum 5. One server crashes. What happens?
2. Why can you not see EC2 memory in CloudWatch by default?
3. A worker crashes halfway through an SQS message. Is the message lost?
4. One order must trigger email, billing and stock updates. What design do you use?
5. Your database is slow because of too many reads. Multi-AZ or read replica?
6. What is a cache miss?
7. Your certificate is in Mumbai but CloudFront does not list it. Why?
8. Why start a WAF rule in Count mode?

<details>
<summary>Answers</summary>

1. The ASG launches a new one to return to 3.
2. AWS cannot see inside the operating system. The CloudWatch agent must send it.
3. No. It was never deleted, so it reappears after the visibility timeout.
4. Fan-out: SNS topic with a separate SQS queue for each system.
5. Read replica, and consider ElastiCache. A standard Multi-AZ standby cannot serve reads.
6. The data is not in the cache, so the app must read the database.
7. CloudFront uses certificates from us-east-1 only.
8. To confirm it does not block real users.

</details>

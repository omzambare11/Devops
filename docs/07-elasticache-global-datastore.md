# ElastiCache Global Datastore

**Assignment (row 16):** Read more about Global Datastore in AWS (ElastiCache)

---

## The short version

**Global Datastore** copies an ElastiCache cluster from one AWS Region to clusters in other Regions automatically. One Region accepts writes; the others serve fast local reads and can take over if the main Region has a problem.

> **Real-life picture:** a newspaper is edited at the head office (primary). Printing centres in other cities (secondaries) receive a copy within moments, so local readers get it quickly. Only the head office can change the content.

## 1. How it works

```mermaid
flowchart LR
    A["App in Mumbai<br/>reads and writes"] --> B["Primary cluster<br/>Mumbai, active"] --> C["Secondary cluster<br/>Singapore, read only"] --> D["App in Singapore<br/>local reads"]
```

| Part | Accepts writes? | Accepts reads? |
|---|---|---|
| Primary (active) cluster | Yes | Yes |
| Secondary (passive) cluster | **No** | Yes |

- Copying is **asynchronous**: the primary does not wait for the other Region. AWS describes typical delay as **under one second**, but this is not a guarantee.
- One primary can have secondaries in **up to two other Regions**.
- An app in a secondary Region must send its **writes to the primary Region**.

## 2. Why use it?

1. **Faster reads worldwide.** Users in Singapore read from Singapore, not Mumbai.
2. **Disaster recovery.** If the primary Region has a serious problem, promote a secondary to primary.

## 3. What happens if the primary Region fails?

**Failover between Regions is not automatic.** You must promote the secondary yourself:

1. Notice the problem, for example through alarms.
2. Promote the secondary cluster to primary.
3. Point the application's writes to the new primary's endpoint.

Because copying is asynchronous, the last few writes before the failure may be missing. This possible loss is called the **RPO** (recovery point). The time taken to recover is the **RTO** (recovery time).

## 4. Do not confuse it with Multi-AZ

| | Multi-AZ | Global Datastore |
|---|---|---|
| Protects against | Failure of a node or an AZ | Failure of a whole Region |
| Copies are in | Same Region | Different Regions |
| Failover | **Automatic** | **Manual** |
| Local reads in other countries | No | Yes |

They work together: use Multi-AZ inside each Region, and Global Datastore between Regions.

## 5. Requirements and limits

| Topic | Rule |
|---|---|
| Engine | Valkey or Redis OSS. **Not Memcached.** |
| Cluster type | Node-based clusters only, **not serverless** |
| Node size | `large` or bigger in supported families such as M5, M6g, M7g, R5, R6g, R7g. Small `t` types do not work. |
| Matching | Same node type, engine version, number of primary nodes and shards in every Region. Replica count can differ. |
| Account | All clusters in the same AWS account |
| Network | Must run in a VPC. IPv6 is not supported. |
| Security | Supports encryption at rest and in transit, and AUTH |
| Mumbai | Supported |

> **Warning:** an existing cluster can be added only as the **primary**. A cluster joining as a secondary has its data wiped and replaced.

## 6. Creating one with the AWS CLI

Reference only. This uses large nodes in two Regions, so it is **not suitable for free practice**.

```bash
# 1. Make an existing cluster the primary
aws elasticache create-global-replication-group \
  --global-replication-group-id-suffix shop \
  --primary-replication-group-id shop-mumbai \
  --region ap-south-1

# 2. Add a secondary in Singapore
#    (use the full ID returned by step 1)
aws elasticache create-replication-group \
  --replication-group-id shop-singapore \
  --replication-group-description "Secondary" \
  --global-replication-group-id <full-global-id> \
  --num-cache-clusters 2 \
  --automatic-failover-enabled \
  --region ap-southeast-1
```

## 7. Monitoring and cost

- Watch the CloudWatch metric `GlobalDatastoreReplicationLag`. A rising value means the secondary is falling behind.
- You pay for the nodes in **every** Region, plus data transfer between Regions.

## 8. When should you use it?

| Use it | Skip it |
|---|---|
| Users in several continents need fast reads | All users are in one country |
| The business needs recovery from a Region failure | Multi-AZ is enough |
| Slightly old data is acceptable | Every read must be the very latest value |

## Key points to remember

- One primary for writes, up to two secondary Regions for reads.
- Asynchronous, usually under one second.
- Promotion is manual.
- Valkey or Redis OSS, node-based, `large` or bigger.

## Check yourself

1. Can an app write to the secondary cluster?
2. Mumbai fails at 2 am. Will Singapore become primary by itself?
3. Why might a user in Singapore briefly see old data?
4. Can you use `cache.t3.micro`?

<details>
<summary>Answers</summary>

1. No. Secondaries are read-only.
2. No. Someone, or your own automation, must promote it.
3. Copying is asynchronous, so a change may not have arrived yet.
4. No. It needs a supported family in size `large` or above.

</details>

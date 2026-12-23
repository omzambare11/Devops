# VPC, AWS Global Coverage and Subnets

**Assignment (row 2):** Read about VPC, AWS Global Coverage and types of subnets

---

## The short version

AWS runs data centres around the world. You choose a **Region** (a location such as Mumbai), and inside it you create a **VPC**, your own private network. You divide the VPC into **subnets**, each placed in one **Availability Zone**. Whether a subnet is public or private depends only on its **route table**.

> **Real-life picture:** the Region is a city, the VPC is your gated housing society, subnets are the wings, the internet gateway is the main gate, route tables are the direction boards, and a security group is the guard at each flat's door.

## 1. AWS Global Coverage

| Term | Meaning | Example or use |
|---|---|---|
| Region | A separate geographic area containing several Availability Zones | Mumbai `ap-south-1`, Hyderabad `ap-south-2` |
| Availability Zone (AZ) | One or more data centres with their own power, cooling and network | `ap-south-1a`, `ap-south-1b`, `ap-south-1c` |
| Edge location | A small site close to users, used to cache content | CloudFront, Route 53 |
| Local Zone | AWS compute and storage placed near a large city | Very low latency apps |
| Wavelength Zone | AWS infrastructure inside a telecom 5G network | Mobile apps on 5G |

AWS listed **39 Regions and 123 Availability Zones** when these notes were written (December 2026). The number keeps growing, so understand the structure rather than memorising the count.

### How to choose a Region

- **Latency:** choose one close to your users. For India, that is usually Mumbai.
- **Law and compliance:** some data must stay inside the country.
- **Service availability:** new services do not reach every Region at once.
- **Cost:** the same server has different prices in different Regions.

### Why AZs matter

AZs in a Region are physically separate but joined by fast private links. If you run servers in two AZs and one fails, the other keeps serving users. This is called **high availability**.

## 2. What is a VPC?

A **Virtual Private Cloud** is a logically isolated network in one Region. You decide its IP range, subnets, routes and firewall rules. A VPC covers **all AZs** in its Region; a subnet lives in **exactly one** AZ.

Every account also gets a **default VPC** (`172.31.0.0/16`) in each Region with a public subnet in each AZ. It is handy for practice. Real projects create their own.

### IP ranges (CIDR)

A CIDR block such as `10.0.0.0/16` describes a range of addresses. The number after the slash is how many bits are fixed. A **bigger number means a smaller network**.

| CIDR | Total addresses | Usable in an AWS subnet |
|---|---|---|
| /16 | 65,536 | Largest VPC or subnet size |
| /20 | 4,096 | 4,091 |
| /24 | 256 | 251 |
| /28 | 16 | 11 (smallest allowed) |

Formula: total = 2 to the power (32 - prefix). For /24 that is 2^8 = 256.

AWS keeps **5 addresses in every subnet**. In `10.0.1.0/24` they are `.0` (network), `.1` (router), `.2` (DNS), `.3` (future use) and `.255` (broadcast).

> Use private ranges: `10.0.0.0/8`, `172.16.0.0/12` or `192.168.0.0/16`. Do not reuse the same range in two VPCs that you may connect later, because overlapping networks cannot be peered.

## 3. Types of subnets

| Type | Route table has | Internet access | Put here |
|---|---|---|---|
| Public | `0.0.0.0/0` to an **internet gateway** | In and out, if the resource has a public IP | Load balancer, NAT gateway, bastion host |
| Private | `0.0.0.0/0` to a **NAT gateway** | Outgoing only | App servers, containers |
| Isolated | Only the `local` route | None | Databases |
| VPN-only | Route to a virtual private gateway | Through the company network | Internal office systems |

**The name does not make a subnet public.** A subnet called "public" with no internet gateway route is still private.

## 4. Building blocks of a VPC

| Part | Job |
|---|---|
| Internet gateway (IGW) | Connects the VPC to the internet. One per VPC. No hourly charge. |
| NAT gateway | Lets private servers start outgoing connections (updates, APIs), while the internet cannot start connections to them. A normal zonal one sits in a **public** subnet. Charged per hour and per GB. |
| Route table | List of rules: traffic for this range goes to this target. The most specific match wins. |
| Security group | Firewall around a resource. **Stateful.** |
| Network ACL | Firewall around a subnet. **Stateless.** |
| VPC endpoint | Private path to AWS services without using the internet. |
| VPC peering | Direct private link between two VPCs. |

### Security group and network ACL

| | Security group | Network ACL |
|---|---|---|
| Protects | A resource (its network interface) | A whole subnet |
| Memory | Stateful: replies are allowed automatically | Stateless: replies need their own rule |
| Rules | Allow only | Allow and deny |
| Order | All rules are checked together | Lowest rule number first; first match wins |
| New one you create | Inbound blocked, outbound allowed | Everything blocked until you add rules |

## 5. The standard two-AZ design

```mermaid
flowchart TB
    NET["Internet"] <--> IGW["Internet gateway"]
    IGW <--> VPC
    subgraph VPC["VPC 10.0.0.0/16 in ap-south-1 (Mumbai)"]
        subgraph AZA["AZ ap-south-1a"]
            PUBA["<b>Public subnet 10.0.1.0/24</b><br/>Load balancer, NAT gateway<br/>Route: 0.0.0.0/0 → internet gateway"]
            PRIA["<b>Private subnet 10.0.11.0/24</b><br/>App server, database<br/>Route: 0.0.0.0/0 → NAT gateway"]
        end
        subgraph AZB["AZ ap-south-1b"]
            PUBB["<b>Public subnet 10.0.2.0/24</b><br/>Load balancer<br/>Route: 0.0.0.0/0 → internet gateway"]
            PRIB["<b>Private subnet 10.0.12.0/24</b><br/>App server, standby database<br/>Route: 0.0.0.0/0 → NAT gateway"]
        end
    end
```

**A user opens the website:**

```mermaid
flowchart LR
    A["User"] --> B["Internet gateway"] --> C["Load balancer<br/>public subnet"] --> D["App server<br/>private subnet"] --> E["Database<br/>private subnet"]
```

**A private server downloads an update:**

```mermaid
flowchart LR
    A["App server<br/>private subnet"] --> B["NAT gateway<br/>public subnet"] --> C["Internet gateway"] --> D["Internet"]
```

This is the same layout you will build in row 14 (Terraform VPC) and draw in row 11 (Draw.io).

> **Cost and availability:** one NAT gateway is cheaper for practice, but if its AZ fails, private servers in the other AZ lose outgoing internet. Production setups often use one per AZ, or a regional NAT gateway.

## 6. When a server is not reachable from the internet

Check these in order:

1. Is the server running, with the application listening on the port?
2. Does it have a public IP or Elastic IP?
3. Does the subnet's route table send `0.0.0.0/0` to an internet gateway?
4. Does the security group allow that port from your IP?
5. Does the network ACL allow traffic **both ways**?

## Key points to remember

- Region > VPC > subnet. A VPC spans AZs; a subnet does not.
- The route table decides whether a subnet is public or private.
- IGW allows two-way traffic. NAT allows outgoing connections only.
- Security groups are stateful; network ACLs are stateless.
- Use at least two AZs for high availability.

## Check yourself

1. Can one subnet cover two AZs?
2. How many usable addresses does a /24 subnet have, and why?
3. A subnet is named "public-1" but its only route is `local`. What type is it?
4. Why does a public NAT gateway sit in a public subnet?
5. You allow port 80 in the security group. Do you need an outbound rule for the reply?

<details>
<summary>Answers</summary>

1. No. A subnet belongs to one AZ.
2. 251, because AWS keeps 5 of the 256 addresses.
3. Isolated. It has no route outside the VPC.
4. It needs the internet gateway route to reach the internet for the private servers.
5. No. Security groups are stateful, so the reply is allowed.

</details>

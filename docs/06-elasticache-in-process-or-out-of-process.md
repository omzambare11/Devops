# Is ElastiCache In-process or Out-of-process?

**Assignment (row 15):** Is ElastiCache an out-of-process or in-process cache?

---

## The answer

**ElastiCache is an out-of-process cache.** It runs on separate servers, outside your application, and the application reaches it over the network. Because many application servers can share it, it is also called a **distributed** or **remote** cache.

## 1. What do the words mean?

A **process** is a running program with its own memory. The question is simply: does the cached data live **inside** the application's memory, or **outside** it?

> **Real-life picture:** an in-process cache is the notebook on your own desk: instant to read, but only you can see it. An out-of-process cache is the shared whiteboard in the office: a few steps away, but everyone sees the same information.

**In-process**

```mermaid
flowchart LR
    A["<b>App server 1</b><br/>App code + its own cache"]
    B["<b>App server 2</b><br/>App code + its own cache"]
```

Two separate copies. They can disagree.

**Out-of-process (ElastiCache)**

```mermaid
flowchart TB
    A["<b>App server 1</b><br/>App code only"] <-->|network| C["<b>ElastiCache</b><br/>One shared cache"]
    B["<b>App server 2</b><br/>App code only"] <-->|network| C
```

Both servers see the same data.

## 2. Comparison

| | In-process | Out-of-process |
|---|---|---|
| Where data lives | Application's own memory | Separate cache server |
| Speed | Fastest, no network | Very fast, but needs a network trip (often under 1 ms) |
| Shared between servers | No | Yes |
| App restarts | Cache is lost | Cache stays |
| Size | Limited by the app's memory | Can grow separately |
| Data format | Normal objects | Must be converted (serialised), for example to JSON |
| If it fails | Fails with the app | App must handle a connection error |
| Cost | No extra service | Extra service to pay for |
| Examples | .NET `IMemoryCache`, Python `lru_cache`, Java Caffeine | ElastiCache (Valkey, Redis OSS, Memcached) |

## 3. How we know ElastiCache is out-of-process

- It has its own **endpoint** (address) and port, normally 6379 for Valkey and Redis OSS, or 11211 for Memcached.
- It runs on its own nodes in your VPC, or as a serverless cache.
- It needs a **security group** that allows your app to connect.
- Restarting your application does not clear it.

## 4. Why it matters: an example

An online shop runs three servers behind a load balancer. A user logs in on server 1.

- **In-process session:** the next request goes to server 2, which does not know the user. The user must log in again.
- **ElastiCache session:** every server reads the same session store, so the user stays logged in.

This is why Auto Scaling works well with an out-of-process cache: servers can come and go without losing sessions.

## 5. Which should you use?

| Situation | Choice |
|---|---|
| One server, small data that rarely changes | In-process |
| Many servers, sessions, shared counters, rate limits | Out-of-process |
| Extremely busy data | Both |

Using both is called **two-level caching**:

```mermaid
flowchart LR
    A["App"] --> B["L1<br/>in-process, a few seconds"] --> C["L2<br/>ElastiCache, a few minutes"] --> D["Database"]
```

The in-process copy should have a short expiry, because it does not know when another server changes the data.

## Answer to write in the assignment

> ElastiCache is an **out-of-process** cache. It runs on separate managed nodes and the application connects to it over the network through an endpoint. The cache is shared by all application servers and survives application restarts. An in-process cache, such as `IMemoryCache`, is faster because it lives in the application's memory, but it is private to one process and is lost when that process stops.

## Check yourself

1. Which is faster, and why?
2. An app with an in-process cache runs on four servers. How many copies of the cache exist?
3. Why do sessions behind a load balancer need a shared cache?

<details>
<summary>Answers</summary>

1. In-process, because there is no network trip or data conversion.
2. Four, and they can hold different values.
3. The next request may reach a different server, which must be able to find the same session.

</details>

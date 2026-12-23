# CloudTrail Event History

**Assignment (row 21):** Open the session's events in Event History and read what is inside (user agent, event time, etc.)

---

## The short version

**CloudTrail** records actions made in your AWS account: **who** did **what**, **when**, **from where**, and whether it worked. **Event history** is its built-in list of the last **90 days**. It is on by default and free to view.

> **Real-life picture:** the visitor register and CCTV at an office gate. CloudWatch, in comparison, is the meter showing how busy the building is.

```mermaid
flowchart LR
    A["You<br/>console, CLI or Terraform"] --> B["AWS API<br/>every action is a call"] --> C["CloudTrail<br/>records it"] --> D["Event history<br/>you read it"]
```

Even a click in the console becomes an API call. That is why creating a bucket by click, CLI or Terraform gives the same event name, `CreateBucket`.

## 1. Do the assignment: step by step

1. Sign in to the AWS console and set the Region to **Mumbai (ap-south-1)**.
2. Do one small, free action to look for, such as creating an empty S3 bucket.
3. Search for **CloudTrail** and open **Event history**.
4. Wait a few minutes if your action is not there yet. Events are not instant.
5. Set the filter **Event name** to `CreateBucket`, or **User name** to your user.
6. Click the event name to open its details.
7. Read the **Event record** (JSON) at the bottom and fill in the table in section 6.
8. Delete the test bucket. Look for the `DeleteBucket` event as well.

**With the CLI**

```bash
aws cloudtrail lookup-events --region ap-south-1 --max-results 5 --lookup-attributes AttributeKey=EventName,AttributeValue=CreateBucket
```

> **Event not visible?** Check the Region first. Event history shows one Region at a time, and IAM events are recorded in **us-east-1 (N. Virginia)**. Also check the default filter: **Read-only = false** hides actions that only view things.

## 2. A sample event

This is a shortened example with made-up values.

```json
{
  "eventVersion": "1.11",
  "userIdentity": {
    "type": "IAMUser",
    "arn": "arn:aws:iam::123456789012:user/student",
    "accountId": "123456789012",
    "userName": "student"
  },
  "eventTime": "2026-12-16T09:30:15Z",
  "eventSource": "s3.amazonaws.com",
  "eventName": "CreateBucket",
  "awsRegion": "ap-south-1",
  "sourceIPAddress": "203.0.113.25",
  "userAgent": "[aws-cli/2.x ... exec-env/...]",
  "requestParameters": { "bucketName": "student-test-bucket" },
  "responseElements": null,
  "eventID": "a1b2c3d4-example",
  "readOnly": false,
  "eventType": "AwsApiCall",
  "recipientAccountId": "123456789012"
}
```

## 3. What each field means

| Field | Question it answers | Notes |
|---|---|---|
| `userIdentity` | **Who?** | Root, IAM user, role or AWS service |
| `eventTime` | **When?** | In **UTC**. Add 5 hours 30 minutes for India. |
| `eventSource` | Which service? | `s3.amazonaws.com`, `ec2.amazonaws.com` |
| `eventName` | **What action?** | `RunInstances`, `CreateBucket` |
| `awsRegion` | Which Region? | `ap-south-1` |
| `sourceIPAddress` | **From where?** | An IP, or an AWS service name |
| `userAgent` | **Using what tool?** | Browser, CLI, Terraform, SDK |
| `requestParameters` | What was asked? | Bucket name, instance type |
| `responseElements` | What came back? | Often `null` for read actions |
| `errorCode`, `errorMessage` | Did it fail? | Present only on failure, such as `AccessDenied` |
| `readOnly` | View or change? | `true` for view only |
| `eventID` | Unique ID of this event | Useful when reporting an issue |

In the sample, `09:30:15Z` is **3:00:15 pm in India**.

### Reading the user agent

| It contains | The action came from |
|---|---|
| `Mozilla/5.0 ...` or `console.amazonaws.com` | Browser, AWS console |
| `aws-cli/2...` | AWS CLI |
| `Terraform/1...` and `terraform-provider-aws` | Terraform |
| `Boto3/...` | Python program |
| A name like `autoscaling.amazonaws.com` | Another AWS service acting for you |

### Identity types

| Type | Meaning |
|---|---|
| `Root` | The account owner. Should be rare; investigate if unexpected. |
| `IAMUser` | A user with long-term sign-in |
| `AssumedRole` | Temporary access through a role, including AWS SSO. See `sessionContext`. |
| `AWSService` | An AWS service |

## 4. Useful events to recognise

| Event name | Meaning |
|---|---|
| `ConsoleLogin` | Someone signed in to the console |
| `RunInstances` | EC2 instance launched |
| `TerminateInstances` | EC2 instance deleted |
| `AuthorizeSecurityGroupIngress` | A port was opened |
| `CreateAccessKey` | New access key created |
| `PutBucketPolicy` | Bucket permissions changed |
| `StopLogging` | A trail was turned off. Suspicious. |

**Example investigation:** a server has disappeared. Filter by event name `TerminateInstances`, open the event, then read `userIdentity` (who), `eventTime` (when), `sourceIPAddress` (where) and `userAgent` (how).

## 5. Types of events, and what Event history does not show

| Type | Example | In Event history? |
|---|---|---|
| Management events | Create a bucket, launch a server, change a policy | **Yes** |
| Data events | Read or upload an S3 object, run a Lambda function | **No** |
| Insights events | Unusual activity detected | No |
| Network activity events | Calls through VPC endpoints | No |

| | Event history | Trail |
|---|---|---|
| Set up | Nothing to do | You create it |
| Kept for | 90 days | As long as you want, in S3 |
| Regions | One at a time | Can cover all Regions |
| Data events | No | Yes, for extra cost |
| Cost | Free | First copy of management events is free; you pay for S3 storage |

Event history cannot be edited or deleted, so it is reliable evidence.

## 6. Fill this in from your own account

| Item | Your value |
|---|---|
| Event name | |
| Event time (UTC) | |
| Event time (India) | |
| User name and identity type | |
| Event source | |
| Source IP address | |
| User agent, and what tool it means | |
| Region | |
| Error code, if any | |

> Before sharing a screenshot, hide your account ID, IP address and access key ID.

## Check yourself

1. An event time is `2026-12-16T18:45:00Z`. What is the time in India?
2. You uploaded a file to S3 but cannot find it in Event history. Why?
3. How can you tell that Terraform created a resource?
4. You created an IAM user but see nothing in Mumbai. Where do you look?
5. What is the difference between CloudTrail and CloudWatch?

<details>
<summary>Answers</summary>

1. 17 December 2026, 12:15 am.
2. Object uploads are data events, which Event history does not show.
3. The `userAgent` contains Terraform.
4. Event history in us-east-1.
5. CloudTrail records who did what. CloudWatch shows performance and logs.

</details>

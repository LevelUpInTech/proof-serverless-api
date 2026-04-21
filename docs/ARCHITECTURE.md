# Architecture

## System Diagram

```
                               ┌──────────────────────┐
                               │   AWS Budgets ($10)  │
                               │  80% / 100% notify   │
                               └───────────┬──────────┘
                                           │
                                           ▼
   ┌────────┐      ┌──────────────────┐   ┌──────────┐      ┌────────────┐
   │ Client │─────►│  API Gateway     │──►│ Lambda   │─────►│ DynamoDB   │
   │ (curl) │      │  (REST, v1)      │   │ (Python) │      │(on-demand) │
   └────────┘      │  validation +    │   └────┬─────┘      └────────────┘
                   │  throttling      │        │
                   │  access logs     │        │
                   └─────────┬────────┘        │
                             │                 │
                             ▼                 ▼
                   ┌──────────────────────────────────┐
                   │      CloudWatch Logs/Metrics     │
                   └────────────────┬─────────────────┘
                                    │
                          ┌─────────┴─────────┐
                          ▼                   ▼
                   ┌──────────────┐    ┌──────────────┐
                   │    Alarms    │    │  Dashboard   │
                   │  (4xx, 5xx,  │    │ p95, errors, │
                   │   Lambda)    │    │ DDB capacity │
                   └──────┬───────┘    └──────────────┘
                          │
                          ▼
                   ┌──────────────┐
                   │   SNS topic  │────► Email to alert_email
                   └──────────────┘
```

## Why this stack

- **API Gateway REST (not HTTP):** we need request validation, API keys/usage plans later, and full CloudWatch integration. HTTP API is cheaper but doesn't support request validators against JSON Schema.
- **Lambda (Python 3.12):** scale-to-zero. The fintech scenario explicitly wants "no cost on nights and weekends." Also the easiest way to show junior + mid engineers a clean event-driven handler.
- **DynamoDB on-demand:** no capacity planning, pay-per-request, fits the bursty fintech profile. PITR enabled to show "production-grade" thinking.
- **OIDC for GitHub Actions:** short-lived STS credentials instead of long-lived access keys. This is the #1 thing that separates a senior DevOps engineer from a junior one in interview conversations about CI/CD.

## Remote state bootstrap (one-time)

Terraform state needs to live somewhere other than your laptop. You need:

1. An S3 bucket with versioning + encryption
2. A DynamoDB table for state locking (`LockID` as primary key, `PAY_PER_REQUEST`)

Quick CLI version:

```bash
REGION=us-east-1
BUCKET=yourname-proof-serverless-tfstate   # must be globally unique
LOCK_TABLE=proof-serverless-tf-locks

aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

aws dynamodb create-table \
  --table-name "$LOCK_TABLE" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "$REGION"
```

Then copy `backend.tf.example` to `backend.tf` and plug in those values.

## Bootstrap OIDC for GitHub Actions

You need an IAM role that your GitHub repo can assume via OIDC. One-time setup via CLI or clickops:

1. **Create the OIDC identity provider** (AWS Console → IAM → Identity providers → Add provider → OpenID Connect):
   - Provider URL: `https://token.actions.githubusercontent.com`
   - Audience: `sts.amazonaws.com`

2. **Create the IAM role `github-actions-terraform`** with trust policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com" },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
      "StringLike": { "token.actions.githubusercontent.com:sub": "repo:LevelUpInTech/proof-serverless-api:*" }
    }
  }]
}
```

3. **Attach policies** — for the Proof Project start with `PowerUserAccess` + a custom policy that allows IAM role creation for this project only. In prod, scope down further.

4. **Set the repo variable** `AWS_ROLE_TO_ASSUME` to the role ARN. Done.

## Data model

DynamoDB table `proof-serverless-api-dev-transactions`:

| Attr        | Type | Description                                 |
|-------------|------|---------------------------------------------|
| `id`        | S    | PK — transaction UUID                       |
| `user_id`   | S    | GSI PK                                      |
| `created_at`| S    | GSI sort key — ISO-8601 timestamp           |
| `amount`    | N    | Transaction amount                          |
| `currency`  | S    | USD / EUR / GBP                             |
| `merchant`  | S    | Merchant name (optional)                    |
| `expires_at`| N    | Optional TTL epoch seconds (future feature) |

GSI `user_id-created_at-index` enables the `GET /transactions?user_id=<id>` query without a full scan.

## Cost profile (estimated, small traffic)

| Service       | Usage                            | Est. monthly cost |
|---------------|----------------------------------|-------------------|
| API Gateway   | 100k requests                    | ~$0.35            |
| Lambda        | 100k invocations × 200ms × 256MB | ~$0.00 (free tier) |
| DynamoDB      | 100k writes + 100k reads         | ~$0.25            |
| CloudWatch    | Logs + custom metrics            | ~$0.50            |
| SNS           | 10 notifications                 | <$0.01            |
| **Total**     |                                  | **< $2 / month**  |

The $10/month budget alarm gives you a 5x buffer and catches runaway bugs early.

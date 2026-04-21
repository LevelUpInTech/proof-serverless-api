# proof-serverless-api

**Deploy a production-grade serverless REST API on AWS — Terraform-provisioned, CI/CD automated, observability wired in, cost-guardrailed.**

This is the starter repo for the **LUIT Academy Proof Project: Serverless API with Terraform (v3)**.

Finish this build and you'll have receipts for your next interview: a live API Gateway URL, a Terraform repo, a GitHub Actions pipeline with OIDC auth, and a CloudWatch dashboard.

> **Community:** [skool.com/luit-academy](https://www.skool.com/luit-academy) · **Author:** Broadus Palmer / LevelUpInTech

---

## What You're Building

A "transactions" REST API for a fintech scenario. Scale-to-zero. Cost-guardrailed. Wired for real observability.

```
Client ──► API Gateway (REST) ──► Lambda (Python) ──► DynamoDB
                      │                    │
                      ▼                    ▼
                CloudWatch Logs     CloudWatch Metrics ──► SNS ──► Email/Slack
                                           │
                                           ▼
                                    AWS Budgets alarm
```

**Endpoints:**
- `POST   /transactions`   — create a transaction
- `GET    /transactions/{id}` — retrieve a transaction
- `GET    /transactions`   — list recent transactions (paginated)

**What gets built:**
- API Gateway REST API with request validation + throttling
- 3 Lambda functions (Python 3.12)
- DynamoDB table (on-demand billing, PITR enabled)
- IAM roles with least-privilege policies
- CloudWatch log groups + metric filters + alarms
- SNS topic for alerts
- AWS Budget with $10/month threshold
- GitHub Actions CI/CD with OIDC (no long-lived AWS keys)

---

## Prerequisites

- AWS account with admin access (sandbox/personal recommended)
- AWS CLI configured locally (`aws configure`)
- Terraform **>= 1.6** installed
- Python **3.12** installed
- GitHub account + a new **public or private repo** you own
- `zip` installed (macOS/Linux have it by default; Windows use WSL or Git Bash)

---

## Part 1 — Deploy Locally

```bash
# 1. Clone the repo
git clone https://github.com/LevelUpInTech/proof-serverless-api.git
cd proof-serverless-api

# 2. Package Lambda functions
./scripts/package_lambda.sh

# 3. Bootstrap remote state (one-time)
#    Edit terraform/backend.tf.example, rename to backend.tf, fill in your bucket name
cp terraform/backend.tf.example terraform/backend.tf
# Then create the S3 bucket + DynamoDB lock table (see docs/ARCHITECTURE.md)

# 4. Deploy
cd terraform
terraform init
terraform plan -var="alert_email=you@example.com"
terraform apply -var="alert_email=you@example.com"
```

Terraform outputs the API Gateway invoke URL. Hit it:

```bash
API_URL=$(terraform output -raw api_invoke_url)

# Create
curl -X POST $API_URL/transactions \
  -H "Content-Type: application/json" \
  -d '{"user_id":"u_123","amount":42.50,"currency":"USD","merchant":"Blue Bottle"}'

# Get (replace ID with what the POST returned)
curl $API_URL/transactions/<id>

# List
curl $API_URL/transactions
```

---

## Part 2 — Wire the CI/CD Pipeline (GitHub Actions + OIDC)

**No long-lived AWS access keys.** You're using OIDC — GitHub issues a short-lived token, AWS verifies it, and hands back temporary credentials.

### 2a. Create the OIDC provider + IAM role in AWS

See `docs/ARCHITECTURE.md` → "Bootstrap OIDC for GitHub Actions." It's a one-time Terraform apply in the `terraform/bootstrap/` path (or do it clickops once and move on).

### 2b. Add repo secrets

In your GitHub repo → Settings → Secrets and variables → Actions → **Repository variables**:

| Name                  | Value                                                     |
|-----------------------|-----------------------------------------------------------|
| `AWS_REGION`          | `us-east-1` (or your region)                              |
| `AWS_ROLE_TO_ASSUME`  | `arn:aws:iam::<account-id>:role/github-actions-terraform` |
| `TF_STATE_BUCKET`     | `<your-tf-state-bucket>`                                  |
| `TF_STATE_LOCK_TABLE` | `<your-tf-lock-table>`                                    |

### 2c. Push and watch it run

```bash
git checkout -b feature/first-deploy
git push -u origin feature/first-deploy
# Open a PR → the plan workflow runs and comments the plan on your PR
# Merge to main → the apply workflow runs
```

---

## Part 3 — Observability + Cost Guardrails

Once deployed, you have:

- **CloudWatch dashboard** — p95 latency, 4xx/5xx counts, Lambda duration, DynamoDB consumed capacity
- **Alarms:**
  - 4xx spike alarm (>10 in 5 min) → SNS → your email
  - 5xx any alarm (>=1 in 1 min) → SNS → your email
  - Lambda error alarm → SNS → your email
- **AWS Budget** — $10/month with email notification at 80% and 100%

CloudWatch Logs Insights queries you'll use in interviews: `scripts/cloudwatch_queries.md`

---

## Repository Layout

```
proof-serverless-api/
├── README.md                    ← you're here
├── LICENSE                      ← MIT
├── .gitignore
├── .github/
│   └── workflows/
│       ├── terraform-plan.yml   ← runs on PRs
│       └── terraform-apply.yml  ← runs on main
├── terraform/
│   ├── providers.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── api_gateway.tf
│   ├── lambda.tf
│   ├── dynamodb.tf
│   ├── iam.tf
│   ├── cloudwatch.tf
│   ├── sns.tf
│   ├── budgets.tf
│   ├── outputs.tf
│   └── backend.tf.example
├── src/
│   └── lambda/
│       ├── create_transaction.py
│       ├── get_transaction.py
│       ├── list_transactions.py
│       └── common.py
├── tests/
│   ├── test_integration.sh
│   └── sample_requests/
│       ├── create.json
│       └── create_invalid.json
├── docs/
│   ├── ARCHITECTURE.md
│   ├── OBSERVABILITY.md
│   └── COST_GUARDRAILS.md
└── scripts/
    ├── package_lambda.sh
    └── cloudwatch_queries.md
```

---

## Clean Up (seriously, do this)

```bash
cd terraform
terraform destroy -var="alert_email=you@example.com"
```

---

## What to Post in Skool When You're Done

Drop these in the comments of the Proof Project post:

1. Screenshot of your API Gateway invoke URL returning a 200
2. Screenshot of your GitHub Actions apply succeeding
3. Screenshot of the CloudWatch dashboard with at least one data point
4. One-sentence reflection: what was the hardest part?

You get priority feedback this week.

---

## Interview Receipts

When a hiring manager asks *"Walk me through a time you built infrastructure from scratch and put it in production"*, you point them here and talk through:

- Why API Gateway + Lambda + DynamoDB vs. ECS/Fargate + RDS (cost, scale-to-zero, ops burden)
- How OIDC eliminates long-lived credential risk
- How your observability stack would catch a production incident
- How the Budget alarm prevents a runaway cost event

**Let's get it.**

— Broadus

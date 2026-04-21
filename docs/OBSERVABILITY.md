# Observability

## What's wired up

- API Gateway **access logs** in JSON (route, status, latency, requestId)
- **X-Ray tracing** on API Gateway stage + each Lambda
- CloudWatch **metric alarms** on 4xx, 5xx, and per-Lambda errors
- **SNS topic** fan-out (email by default; see COST_GUARDRAILS.md for Slack)
- **CloudWatch dashboard** — request count, p50/p95/p99 latency, Lambda duration, DynamoDB capacity

## SLOs to claim in interviews

These are the SLOs this stack is designed to hit at low-to-moderate traffic:

| SLI                         | SLO                  | How it's measured                  |
|-----------------------------|----------------------|------------------------------------|
| Availability (2xx rate)     | 99.9% monthly        | `(Count - 5XXError) / Count`       |
| API latency (p95)           | < 500 ms             | `Latency` metric, p95 statistic    |
| Error budget burn rate      | < 2x for 1h          | Burn-rate alert (see below)        |

## Alarms explained

**`api-4xx-spike`** — fires when API Gateway returns >10 4XX in 5 minutes. Usually means a client is malformed OR you shipped a breaking change.

**`api-5xx-any`** — fires on any single 5XX within a minute. 5xx is a you-problem, and you want to know immediately.

**`lambda-<name>-errors`** — fires on any Lambda error. Catches unhandled exceptions that API Gateway might translate into 502s.

## Suggested "burn rate" alert (add later)

For a 99.9% SLO, a fast-burn alarm is: 5xx rate > 2% over 1 hour. That's a 20x burn — you'd exhaust your monthly budget in 1.5 days.

```hcl
resource "aws_cloudwatch_metric_alarm" "fast_burn" {
  alarm_name          = "${local.name_prefix}-fast-burn"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  threshold           = 0.02

  metric_query {
    id          = "e1"
    expression  = "m5xx / m_total"
    label       = "5xx ratio"
    return_data = true
  }
  metric_query {
    id = "m5xx"
    metric {
      metric_name = "5XXError"
      namespace   = "AWS/ApiGateway"
      period      = 3600
      stat        = "Sum"
      dimensions = {
        ApiName = aws_api_gateway_rest_api.api.name
        Stage   = aws_api_gateway_stage.this.stage_name
      }
    }
  }
  metric_query {
    id = "m_total"
    metric {
      metric_name = "Count"
      namespace   = "AWS/ApiGateway"
      period      = 3600
      stat        = "Sum"
      dimensions = {
        ApiName = aws_api_gateway_rest_api.api.name
        Stage   = aws_api_gateway_stage.this.stage_name
      }
    }
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}
```

## Tips for using the dashboard in interviews

The dashboard URL is a Terraform output. Open it during the interview and walk the hiring manager through:

1. **Request volume panel** — "This is how traffic ebbs and flows. I chose on-demand DynamoDB because of this pattern."
2. **Latency panel** — "I track p95 and p99, not just averages. p99 is where your worst users live."
3. **Lambda duration panel** — "If p95 creeps up, I check whether it's cold starts (tune provisioned concurrency) or downstream (DDB throttling)."
4. **DynamoDB capacity** — "Even on on-demand, I watch consumed capacity to plan when I'd switch to provisioned + autoscaling."

That's a senior-engineer answer.

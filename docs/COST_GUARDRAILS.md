# Cost Guardrails

AWS costs become runaway because of three things: recursion, traffic spikes from bad actors, and forgotten resources. This stack defends against all three.

## Defense layers

**Layer 1 — AWS Budgets alarm ($10/mo):**
Notifies at 80% actual and 100% forecasted. Gives you a ~2 day warning before you actually bleed money.

**Layer 2 — API Gateway throttling (rate 100/sec, burst 50):**
Hard cap at the edge. Even if someone pounds the URL, you can't Lambda-invoke faster than API Gateway lets through.

**Layer 3 — DynamoDB on-demand:**
Pay-per-request with no provisioned min. If there's zero traffic, there's zero cost beyond storage (~$0.25/GB-month).

**Layer 4 — Log retention (14 days):**
CloudWatch Logs charge is a sneaky cost sink. 14 days is enough for debugging and postmortems without hoarding.

## Extending alerts to Slack (optional, real-world move)

To route SNS notifications into a Slack channel instead of (or in addition to) email:

1. Create an **AWS Chatbot** Slack client and configure it to your workspace.
2. Configure a channel in Chatbot and subscribe it to the SNS topic `proof-serverless-api-dev-alerts`.
3. Done — alarms post to Slack with the usual CloudWatch formatting.

Terraform snippet:

```hcl
resource "aws_chatbot_slack_channel_configuration" "alerts" {
  configuration_name = "${local.name_prefix}-slack"
  slack_team_id      = "<your-workspace-id>"
  slack_channel_id   = "<channel-id>"
  iam_role_arn       = aws_iam_role.chatbot.arn
  sns_topic_arns     = [aws_sns_topic.alerts.arn]
}
```

(Requires the Chatbot IAM role with `CloudWatchReadOnlyAccess`.)

## Interview answer: "How would you prevent a runaway AWS bill?"

You now have a real answer:

> "I layer it. Budgets give me a forecast alert a day or two out. API Gateway throttling caps the firehose at the edge. I pick DynamoDB on-demand so there's no provisioned floor. Logs have a 14-day retention. And I have a CloudWatch alarm on Lambda Errors so I know immediately if I've introduced a recursion bug — because recursion is how most serverless bills blow up."

That's a Senior+ answer.

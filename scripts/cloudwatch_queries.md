# CloudWatch Logs Insights — queries to know by heart

Use these on `/aws/apigateway/proof-serverless-api-dev-access` and `/aws/lambda/proof-serverless-api-dev-*`.

## Access log — slowest requests (p99 offenders)

```
fields @timestamp, requestId, httpMethod, resourcePath, status, latency
| filter ispresent(latency)
| sort latency desc
| limit 25
```

## Access log — 5xx hunting

```
fields @timestamp, requestId, httpMethod, resourcePath, status, responseLength
| filter status >= 500
| sort @timestamp desc
| limit 50
```

## Access log — request rate by endpoint (last hour)

```
fields @timestamp, resourcePath
| stats count(*) as requests by resourcePath
| sort requests desc
```

## Lambda — find exceptions

```
fields @timestamp, @message
| filter @message like /ERROR|Exception|Traceback/
| sort @timestamp desc
| limit 50
```

## Lambda — cold start detection

```
fields @timestamp, @message, @initDuration
| filter ispresent(@initDuration)
| stats count(*) as cold_starts, avg(@initDuration) as avg_init_ms by bin(5m)
```

## Lambda — slow invocations per function

```
fields @timestamp, @duration
| stats
    count(*) as invocations,
    pct(@duration, 50) as p50_ms,
    pct(@duration, 95) as p95_ms,
    pct(@duration, 99) as p99_ms
    by bin(5m)
```

---

## How to use in an interview

Hiring manager: *"A customer reports the API is slow. Walk me through your first five minutes."*

You:

1. "Open CloudWatch dashboard — check p95 latency panel. If it's a recent spike, I know it's not a steady-state issue."
2. "Jump to Logs Insights on the access log. Run the p99 offenders query. That tells me which route is slow."
3. "Switch to the Lambda log for that route. Run the cold-start detection query. If cold starts are the cause, I add provisioned concurrency for that function."
4. "If not cold starts, I check DynamoDB throttling metrics. `ThrottledRequests` spikes tell me I need to raise the on-demand ceiling or switch keys."
5. "If nothing obvious, I look at X-Ray traces. That surfaces downstream bottlenecks — external HTTP calls, for example."

That's the whole diagnosis playbook in under five minutes. You'll get an offer.

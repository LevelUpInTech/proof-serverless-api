output "api_invoke_url" {
  description = "Base URL for invoking the API. Append /transactions."
  value       = "https://${aws_api_gateway_rest_api.api.id}.execute-api.${data.aws_region.current.name}.amazonaws.com/${aws_api_gateway_stage.this.stage_name}"
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.transactions.name
}

output "sns_alert_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "cloudwatch_dashboard_url" {
  value = "https://${data.aws_region.current.name}.console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}

output "lambda_function_names" {
  value = { for k, v in aws_lambda_function.api : k => v.function_name }
}

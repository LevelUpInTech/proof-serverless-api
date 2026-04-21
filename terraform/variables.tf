variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment tag (dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Short project identifier used in resource names."
  type        = string
  default     = "proof-serverless-api"
}

variable "alert_email" {
  description = "Email address to receive CloudWatch alarms + budget notifications."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly cost budget in USD. Triggers alert at 80% and 100%."
  type        = number
  default     = 10
}

variable "api_stage_name" {
  description = "API Gateway deployment stage name."
  type        = string
  default     = "v1"
}

variable "lambda_runtime" {
  description = "Lambda runtime."
  type        = string
  default     = "python3.12"
}

variable "lambda_memory_mb" {
  description = "Lambda memory size in MB."
  type        = number
  default     = 256
}

variable "lambda_timeout_seconds" {
  description = "Lambda timeout in seconds."
  type        = number
  default     = 10
}

variable "api_throttle_burst_limit" {
  description = "API Gateway throttle burst limit per second."
  type        = number
  default     = 50
}

variable "api_throttle_rate_limit" {
  description = "API Gateway throttle rate limit per second."
  type        = number
  default     = 100
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 14
}

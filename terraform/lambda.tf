########################################
# Lambda package (built by scripts/package_lambda.sh)
########################################

# Each handler is packaged into its own zip by the build script.
# The build artifacts live in ../build/<name>.zip

locals {
  lambda_build_dir = "${path.module}/../build"
  lambda_functions = {
    create = {
      handler = "create_transaction.handler"
      zip     = "${path.module}/../build/create_transaction.zip"
    }
    get = {
      handler = "get_transaction.handler"
      zip     = "${path.module}/../build/get_transaction.zip"
    }
    list = {
      handler = "list_transactions.handler"
      zip     = "${path.module}/../build/list_transactions.zip"
    }
  }
}

resource "aws_cloudwatch_log_group" "lambda" {
  for_each          = local.lambda_functions
  name              = "/aws/lambda/${local.name_prefix}-${each.key}"
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "api" {
  for_each = local.lambda_functions

  function_name    = "${local.name_prefix}-${each.key}"
  role             = aws_iam_role.lambda_exec.arn
  runtime          = var.lambda_runtime
  handler          = each.value.handler
  filename         = each.value.zip
  source_code_hash = filebase64sha256(each.value.zip)
  memory_size      = var.lambda_memory_mb
  timeout          = var.lambda_timeout_seconds

  environment {
    variables = {
      TABLE_NAME     = aws_dynamodb_table.transactions.name
      GSI_USER_INDEX = "user_id-created_at-index"
      LOG_LEVEL      = "INFO"
    }
  }

  tracing_config {
    mode = "Active"
  }

  depends_on = [aws_cloudwatch_log_group.lambda]
}

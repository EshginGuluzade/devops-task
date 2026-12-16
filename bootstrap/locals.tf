locals {
  github_sub_prefix     = "repo:${var.github_repository}"
  environment_state_key = "environments/${var.environment}/terraform.tfstate"
  account_id            = data.aws_caller_identity.current.account_id

  # Resources created by environments folder carry this tag - pipeline (terraform workflows) roles may only manage those
  owner_tag = "pipeline"

  kms_key_arns   = "arn:aws:kms:eu-west-1:${local.account_id}:key/*"
  kms_alias_arns = ["arn:aws:kms:eu-west-1:${local.account_id}:alias/${var.environment}-app"]

  ec2_arn_prefix          = "arn:aws:ec2:eu-west-1:${local.account_id}"
  flow_logs_log_group_arn = "arn:aws:logs:eu-west-1:${local.account_id}:log-group:/aws/vpc/${var.environment}-flow-logs"
  flow_logs_role_arn      = "arn:aws:iam::${local.account_id}:role/${var.environment}-vpc-flow-logs"

  # Resource types templates/vpc creates
  vpc_resource_arns = [
    "${local.ec2_arn_prefix}:vpc/*",
    "${local.ec2_arn_prefix}:subnet/*",
    "${local.ec2_arn_prefix}:route-table/*",
    "${local.ec2_arn_prefix}:vpc-endpoint/*",
    "${local.ec2_arn_prefix}:vpc-flow-log/*",
    "${local.ec2_arn_prefix}:security-group/*",
  ]

  ecr_repository_arn = "arn:aws:ecr:eu-west-1:${local.account_id}:repository/${var.environment}-health-check"

  requests_table_arn = "arn:aws:dynamodb:eu-west-1:${local.account_id}:table/${var.environment}-requests-db"

  health_check_function_arn  = "arn:aws:lambda:eu-west-1:${local.account_id}:function:${var.environment}-health-check-function"
  health_check_role_arn      = "arn:aws:iam::${local.account_id}:role/${var.environment}-health-check-lambda"
  health_check_log_group_arn = "arn:aws:logs:eu-west-1:${local.account_id}:log-group:/aws/lambda/${var.environment}-health-check-function"

  apigateway_arn_prefix           = "arn:aws:apigateway:eu-west-1::"
  api_gateway_cloudwatch_role_arn = "arn:aws:iam::${local.account_id}:role/${var.environment}-api-gateway-cloudwatch"
  api_gateway_logging_policy_arn  = "arn:aws:iam::aws:policy/service-role/AmazonAPIGatewayPushToCloudWatchLogs"
  health_check_api_log_group_arn  = "arn:aws:logs:eu-west-1:${local.account_id}:log-group:/aws/apigateway/${var.environment}-health-check-api"

  # IAM roles the pipeline will create for workloads
  workload_role_arns = [
    local.flow_logs_role_arn,
    local.health_check_role_arn,
    local.api_gateway_cloudwatch_role_arn,
  ]
}

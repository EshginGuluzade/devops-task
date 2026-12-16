module "table" {
  source = "../../templates/dynamodb"

  name                        = "${var.environment}-requests-db"
  kms_key_arn                 = var.kms_key_arn
  deletion_protection_enabled = var.table_deletion_protection
}

data "aws_region" "current" {}

# Newest image in the repository - only used when the function is first created (ignore_changes in templates/lambda)
data "aws_ecr_image" "latest" {
  repository_name = var.ecr_repository_name
  most_recent     = true
}

# No inbound rules; outbound only HTTPS to DynamoDB through the gateway endpoint
resource "aws_security_group" "lambda" {
  name        = "${var.environment}-health-check-lambda-sg"
  description = "health-check Lambda: HTTPS to DynamoDB only"
  vpc_id      = var.vpc_id
}

resource "aws_vpc_security_group_egress_rule" "dynamodb" {
  security_group_id = aws_security_group.lambda.id
  description       = "HTTPS to DynamoDB"
  prefix_list_id    = var.dynamodb_prefix_list_id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

data "aws_iam_policy_document" "function" {
  # Only through the VPC endpoint so credentials are useless outside the VPC
  statement {
    sid       = "SaveRequests"
    actions   = ["dynamodb:PutItem"]
    resources = [module.table.table_arn]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceVpce"
      values   = [var.dynamodb_endpoint_id]
    }
  }

  statement {
    sid       = "UseTableKey"
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = [var.kms_key_arn]

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["dynamodb.${data.aws_region.current.region}.amazonaws.com"]
    }
  }
}

module "function" {
  source = "../../templates/lambda"

  function_name = "${var.environment}-health-check-function"
  role_name     = "${var.environment}-health-check-lambda"
  image_uri     = data.aws_ecr_image.latest.image_uri
  memory_size   = 256
  timeout       = 5

  environment_variables = {
    TABLE_NAME = module.table.table_name
  }

  subnet_ids         = var.private_subnet_ids
  security_group_ids = [aws_security_group.lambda.id]

  log_retention_in_days = var.log_retention_in_days
  kms_key_arn           = var.kms_key_arn
  policy_json           = data.aws_iam_policy_document.function.json
}

module "api" {
  source = "../../templates/api-gateway"

  name       = "${var.environment}-health-check"
  stage_name = var.environment
  path_part  = "health"
  methods    = ["GET", "POST"]

  # POST without "payload" gets 400 from API Gateway; the function checks it again
  request_body_schemas = {
    POST = jsonencode({
      "$schema" = "http://json-schema.org/draft-04/schema#"
      title     = "HealthCheckPost"
      type      = "object"
      required  = ["payload"]
    })
  }

  lambda_function_name = module.function.function_name
  lambda_invoke_arn    = module.function.invoke_arn

  throttle_rate_limit  = var.api_throttle_rate_limit
  throttle_burst_limit = var.api_throttle_burst_limit
  quota_per_day        = var.api_quota_per_day

  log_retention_in_days = var.log_retention_in_days
  kms_key_arn           = var.kms_key_arn
  cloudwatch_role_arn   = var.api_gateway_cloudwatch_role_arn
}

# https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-lambda-proxy-integrations.html

resource "aws_api_gateway_rest_api" "this" {
  name = "${var.name}-api"

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

resource "aws_api_gateway_resource" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_rest_api.this.root_resource_id
  path_part   = var.path_part
}

# Requests whose body does not match defined method's model get 400 from API Gateway and never reach lamdba
# https://docs.aws.amazon.com/apigateway/latest/developerguide/api-gateway-method-request-validation.html
resource "aws_api_gateway_request_validator" "body" {
  count = length(var.request_body_schemas) > 0 ? 1 : 0

  rest_api_id           = aws_api_gateway_rest_api.this.id
  name                  = "body"
  validate_request_body = true
}

resource "aws_api_gateway_model" "body" {
  for_each = var.request_body_schemas

  rest_api_id  = aws_api_gateway_rest_api.this.id
  name         = "${title(lower(each.key))}Body"
  content_type = "application/json"
  schema       = each.value
}

resource "aws_api_gateway_method" "this" {
  for_each = toset(var.methods)

  rest_api_id      = aws_api_gateway_rest_api.this.id
  resource_id      = aws_api_gateway_resource.this.id
  http_method      = each.key
  authorization    = "NONE"
  api_key_required = true

  request_validator_id = contains(keys(var.request_body_schemas), each.key) ? aws_api_gateway_request_validator.body[0].id : null
  request_models       = contains(keys(var.request_body_schemas), each.key) ? { "application/json" = aws_api_gateway_model.body[each.key].name } : null
}

resource "aws_api_gateway_integration" "this" {
  for_each = aws_api_gateway_method.this

  rest_api_id             = aws_api_gateway_rest_api.this.id
  resource_id             = aws_api_gateway_resource.this.id
  http_method             = each.value.http_method
  type                    = "AWS_PROXY"
  integration_http_method = "POST"
  uri                     = var.lambda_invoke_arn
}

resource "aws_lambda_permission" "this" {
  statement_id  = "AllowApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.this.execution_arn}/${var.stage_name}/*/${var.path_part}"
}

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.this,
      aws_api_gateway_request_validator.body,
      aws_api_gateway_model.body,
      aws_api_gateway_method.this,
      aws_api_gateway_integration.this,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_cloudwatch_log_group" "access" {
  name              = "/aws/apigateway/${var.name}-api"
  retention_in_days = var.log_retention_in_days
  kms_key_id        = var.kms_key_arn
}

# Access logging fails until the account has a CloudWatch role ( from stack/ folder), and nothing else links the stage to it
# TODO: maybe we can craete a DAG by having splitting to logical workspaces that will depend on each other
# smth like workspace01 --> workpsace02 - or maybe i don't understand it properly
# so not sure yet - will come beack to it
resource "terraform_data" "account_logging" {
  input = var.cloudwatch_role_arn
}

resource "aws_api_gateway_stage" "this" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  deployment_id = aws_api_gateway_deployment.this.id
  stage_name    = var.stage_name

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.access.arn
    format = jsonencode({
      requestId    = "$context.requestId"
      ip           = "$context.identity.sourceIp"
      requestTime  = "$context.requestTime"
      httpMethod   = "$context.httpMethod"
      resourcePath = "$context.resourcePath"
      status       = "$context.status"
      latency      = "$context.responseLatency"
      error        = "$context.error.message"
    })
  }

  depends_on = [terraform_data.account_logging]
}

resource "aws_api_gateway_method_settings" "all" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  stage_name  = aws_api_gateway_stage.this.stage_name
  method_path = "*/*"

  settings {
    throttling_rate_limit  = var.throttle_rate_limit
    throttling_burst_limit = var.throttle_burst_limit
    logging_level          = "OFF"
    data_trace_enabled     = false
  }
}

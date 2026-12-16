variable "name" {
  description = "Name prefix: the API is <name>-api, the key <name>-key, the usage plan <name>-usage-plan"
  type        = string
}

variable "stage_name" {
  description = "Stage name, the first part of the URL path"
  type        = string
}

variable "path_part" {
  description = "Resource path under the stage (ex: health)"
  type        = string
}

variable "methods" {
  description = "HTTP methods on the path, each pwill be proxied to the function (ex: [\"GET\", \"POST\"])"
  type        = list(string)
}

variable "request_body_schemas" {
  description = "Method => JSON schema for validating the request body, if any"
  type        = map(string)
  default     = {}
}

variable "lambda_function_name" {
  description = "Lambda function that API Gateway invokes"
  type        = string
}

variable "lambda_invoke_arn" {
  description = "Invoke ARN of the function, for the proxy integration"
  type        = string
}

variable "throttle_rate_limit" {
  description = "Throttle rate limit"
  type        = number
}

variable "throttle_burst_limit" {
  description = "Throttle burst limit"
  type        = number
}

variable "quota_per_day" {
  description = "Requests per day per API key"
  type        = number
}

variable "log_retention_in_days" {
  description = "Days to keep the access logs"
  type        = number
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the access log group"
  type        = string
}

variable "cloudwatch_role_arn" {
  description = "CloudWatch role from the account's API Gateway settings"
  type        = string
}

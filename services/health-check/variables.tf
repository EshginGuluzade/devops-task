# in reality i would not have this var but task asks env as prefix
variable "environment" {
  description = "The environment this service is for (staging or production)"
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "The environment must be either 'staging' or 'production'."
  }
}

variable "kms_key_arn" {
  description = "App KMS key that encrypts the service's data"
  type        = string
}

variable "table_deletion_protection" {
  description = "Block deleting the requests table until this is turned off"
  type        = bool
}

variable "ecr_repository_name" {
  description = "ECR repository with the service's image"
  type        = string
}

variable "vpc_id" {
  description = "VPC the function runs in"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets for the function"
  type        = list(string)
}

variable "dynamodb_endpoint_id" {
  description = "DynamoDB gateway endpoint ID- the function may write to the table only through it"
  type        = string
}

variable "dynamodb_prefix_list_id" {
  description = "DynamoDB prefix list ID, for the security group's outbound rule"
  type        = string
}

variable "log_retention_in_days" {
  description = "Days to keep the function's logs"
  type        = number
}

variable "api_gateway_cloudwatch_role_arn" {
  description = "CloudWatch role from the account's API Gateway settings (stack/), needed for access logs"
  type        = string
}

variable "api_throttle_rate_limit" {
  description = "API requests per second"
  type        = number
}

variable "api_throttle_burst_limit" {
  description = "API burst of requests above the rate"
  type        = number
}

variable "api_quota_per_day" {
  description = "API requests per day per API key"
  type        = number
}

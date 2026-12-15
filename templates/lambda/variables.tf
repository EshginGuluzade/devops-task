variable "function_name" {
  description = "Function name"
  type        = string
}

variable "role_name" {
  description = "Execution role name"
  type        = string
}

variable "image_uri" {
  description = "Image for the first deploy; later deploys are done by the app workflow"
  type        = string
}

variable "architecture" {
  description = "x86_64 or arm64, must match the image"
  type        = string
  default     = "x86_64"
}

variable "memory_size" {
  description = "Memory in MB"
  type        = number
}

variable "timeout" {
  description = "Timeout in seconds"
  type        = number
}

variable "environment_variables" {
  description = "Environment variables for the function"
  type        = map(string)
}

variable "subnet_ids" {
  description = "Private subnets the function's network interfaces go into"
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security groups of the function"
  type        = list(string)
}

variable "log_retention_in_days" {
  description = "Days to keep the function's logs"
  type        = number
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the log group"
  type        = string
}

variable "policy_json" {
  description = "IAM policy JSON with the function's own permissions - logs and VPC access are added by this module"
  type        = string
}

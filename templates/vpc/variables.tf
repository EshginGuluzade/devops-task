variable "name" {
  description = "Name prefix for every resource (ex: staging gives staging-vpc, staging-private-a)"
  type        = string
}

variable "cidr_block" {
  description = "VPC IP range (ex: 10.10.0.0/16)"
  type        = string
}

variable "private_subnets" {
  description = "Private subnets: availability zone letter => IP range (ex: { a = \"10.10.1.0/24\" })"
  type        = map(string)
}

variable "enable_dynamodb_endpoint" {
  description = "Add a DynamoDB gateway endpoint, so DynamoDB is reachable without internet"
  type        = bool
  # TODO: probably default should be true - will check later
  default     = false
}

variable "flow_logs_retention_in_days" {
  description = "Days to keep VPC flow logs"
  type        = number
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the flow logs log group"
  type        = string
}

variable "environment" {
  description = "The environment this account baseline is for (staging or production)"
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "The environment must be either 'staging' or 'production'."
  }
}

variable "vpc_cidr_block" {
  description = "VPC IP range (ex: 10.10.0.0/16)"
  type        = string
}

variable "private_subnets" {
  description = "Private subnets: availability zone letter => IP range (ex: { a = \"10.10.1.0/24\" })"
  type        = map(string)
}

variable "log_retention_in_days" {
  description = "Days to keep VPC flow logs"
  type        = number
}

variable "ecr_force_delete" {
  description = "Let terraform destroy delete the ECR repository even if it still has images"
  type        = bool
}

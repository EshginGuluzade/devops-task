variable "name" {
  description = "Key name, already prefixed with the environment (ex: staging-app). Becomes alias/<name>."
  type        = string
}

variable "description" {
  description = "What the key encrypts"
  type        = string
}

variable "allow_cloudwatch_logs" {
  description = "Let CloudWatch Logs use the key for this account's log groups"
  type        = bool
  default     = false
}

variable "deletion_window_in_days" {
  description = "Days the key waits in pending deletion before it is gone [7-30]"
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "The deletion window must be between 7 and 30 days."
  }
}

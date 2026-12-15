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

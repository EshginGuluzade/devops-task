variable "name" {
  description = "Repository name"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the images"
  type        = string
}

variable "max_image_count" {
  description = "Images to keep; older ones are deleted by the lifecycle policy"
  type        = number
  default     = 30
}

variable "allow_lambda_pull" {
  description = "Let Lambda functions in this account pull images (repository policy)"
  type        = bool
  default     = false
}

variable "force_delete" {
  description = "Let terraform destroy delete the repository even if it still has images"
  type        = bool
  default     = false
}

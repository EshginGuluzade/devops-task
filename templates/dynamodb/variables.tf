variable "name" {
  description = "Table name"
  type        = string
}

variable "partition_key" {
  description = "Partition key attribute"
  type        = string
  default     = "id"
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the table"
  type        = string
}

variable "deletion_protection_enabled" {
  description = "Block deleting the table until this is turned off"
  type        = bool
  default     = true
}

output "terraform_state_bucket_name" {
  description = "Name of the Terraform state bucket"
  value       = aws_s3_bucket.terraform_state.bucket
}

output "terraform_state_kms_key_arn" {
  description = "ARN of the KMS key that encrypts the state bucket"
  value       = aws_kms_key.terraform_state.arn
}

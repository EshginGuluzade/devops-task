output "key_arn" {
  description = "Key ARN"
  value       = aws_kms_key.this.arn
}

output "alias_name" {
  description = "Key alias"
  value       = aws_kms_alias.this.name
}

output "app_key_arn" {
  description = "App KMS key ARN"
  value       = module.app_key.key_arn
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "dynamodb_endpoint_id" {
  description = "DynamoDB gateway endpoint ID"
  value       = module.vpc.dynamodb_endpoint_id
}

output "dynamodb_prefix_list_id" {
  description = "DynamoDB prefix list ID"
  value       = module.vpc.dynamodb_prefix_list_id
}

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

output "ecr_repository_name" {
  description = "ECR repository name"
  value       = module.ecr.repository_name
}

output "ecr_repository_arn" {
  description = "ECR repository ARN"
  value       = module.ecr.repository_arn
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}

output "api_gateway_cloudwatch_role_arn" {
  description = "CloudWatch role in the account's API Gateway settings"
  value       = aws_api_gateway_account.this.cloudwatch_role_arn
}

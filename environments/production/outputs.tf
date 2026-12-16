output "health_check_url" {
  description = "Health check URL"
  value       = module.health_check.url
}

output "health_check_api_key_id" {
  description = "API key ID: aws apigateway get-api-key --api-key <id> --include-value --query value --output text"
  value       = module.health_check.api_key_id
}

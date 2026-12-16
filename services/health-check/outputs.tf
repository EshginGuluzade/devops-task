output "url" {
  description = "Health check URL"
  value       = module.api.url
}

output "api_key_id" {
  description = "API key ID"
  value       = module.api.api_key_id
}

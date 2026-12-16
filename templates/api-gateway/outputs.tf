output "rest_api_id" {
  description = "REST API ID"
  value       = aws_api_gateway_rest_api.this.id
}

output "url" {
  description = "Full URL of the path"
  value       = "${aws_api_gateway_stage.this.invoke_url}/${var.path_part}"
}

output "api_key_id" {
  description = "API key ID"
  value       = aws_api_gateway_api_key.this.id
}

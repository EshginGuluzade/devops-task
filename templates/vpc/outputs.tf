output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = [for subnet in aws_subnet.private : subnet.id]
}

output "dynamodb_endpoint_id" {
  description = "DynamoDB gateway endpoint ID"
  value       = one(aws_vpc_endpoint.dynamodb[*].id)
}

output "dynamodb_prefix_list_id" {
  description = "DynamoDB prefix list ID"
  value       = one(aws_vpc_endpoint.dynamodb[*].prefix_list_id)
}

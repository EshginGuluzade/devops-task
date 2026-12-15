output "repository_name" {
  description = "Repository name"
  value       = aws_ecr_repository.this.name
}

output "repository_arn" {
  description = "Repository ARN"
  value       = aws_ecr_repository.this.arn
}

output "repository_url" {
  description = "Repository URL, for docker push and the Lambda image URI"
  value       = aws_ecr_repository.this.repository_url
}

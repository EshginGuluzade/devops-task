variable "environment" {
  description = "The environment to deploy to (staging or production)"
  type        = string

  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "The environment must be either 'staging' or 'production'."
  }
}

variable "github_repository" {
  description = "GitHub repo allowed to assume the deploy roles, as it appears in the OIDC sub claim: OWNER@OWNER_ID/REPO@REPO_ID"
  type        = string
}
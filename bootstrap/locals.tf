locals {
  github_sub_prefix     = "repo:${var.github_repository}"
  environment_state_key = "environments/${var.environment}/terraform.tfstate"
}

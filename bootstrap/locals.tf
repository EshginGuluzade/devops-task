locals {
  github_sub_prefix     = "repo:${var.github_repository}"
  environment_state_key = "environments/${var.environment}/terraform.tfstate"

  kms_key_arns   = "arn:aws:kms:eu-west-1:${data.aws_caller_identity.current.account_id}:key/*"
  kms_alias_arns = ["arn:aws:kms:eu-west-1:${data.aws_caller_identity.current.account_id}:alias/${var.environment}-app"]
  kms_owner_tag  = "pipeline"
}

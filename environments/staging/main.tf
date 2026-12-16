module "stack" {
  source = "../../stack"

  environment = local.environment

  vpc_cidr_block = "10.10.0.0/16"
  private_subnets = {
    a = "10.10.1.0/24"
    b = "10.10.2.0/24"
  }
  log_retention_in_days = 7
  ecr_force_delete      = true
}

module "health_check" {
  source = "../../services/health-check"

  environment = local.environment

  kms_key_arn = module.stack.app_key_arn

  # for now set to false for develpoemt purposes
  table_deletion_protection = false

  ecr_repository_name     = module.stack.ecr_repository_name
  vpc_id                  = module.stack.vpc_id
  private_subnet_ids      = module.stack.private_subnet_ids
  dynamodb_endpoint_id    = module.stack.dynamodb_endpoint_id
  dynamodb_prefix_list_id = module.stack.dynamodb_prefix_list_id
  log_retention_in_days   = 7

  api_gateway_cloudwatch_role_arn = module.stack.api_gateway_cloudwatch_role_arn
  api_throttle_rate_limit         = 5
  api_throttle_burst_limit        = 10
  api_quota_per_day               = 1000
}

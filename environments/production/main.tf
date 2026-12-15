module "stack" {
  source = "../../stack"

  environment = local.environment

  vpc_cidr_block = "10.20.0.0/16"
  private_subnets = {
    a = "10.20.1.0/24"
    b = "10.20.2.0/24"
  }
  log_retention_in_days = 30
  ecr_force_delete      = false
}

module "health_check" {
  source = "../../services/health-check"

  environment = local.environment

  kms_key_arn               = module.stack.app_key_arn
  table_deletion_protection = true

  ecr_repository_name     = module.stack.ecr_repository_name
  vpc_id                  = module.stack.vpc_id
  private_subnet_ids      = module.stack.private_subnet_ids
  dynamodb_endpoint_id    = module.stack.dynamodb_endpoint_id
  dynamodb_prefix_list_id = module.stack.dynamodb_prefix_list_id
  log_retention_in_days   = 30
}

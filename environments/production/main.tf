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
}

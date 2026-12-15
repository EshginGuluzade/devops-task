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

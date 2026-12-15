module "app_key" {
  source = "../templates/kms"

  name                  = "${var.environment}-app"
  description           = "${var.environment} app data: DynamoDB, ECR and log groups"
  allow_cloudwatch_logs = true
}

module "vpc" {
  source = "../templates/vpc"

  name                        = var.environment
  cidr_block                  = var.vpc_cidr_block
  private_subnets             = var.private_subnets
  enable_dynamodb_endpoint    = true
  flow_logs_retention_in_days = var.log_retention_in_days
  kms_key_arn                 = module.app_key.key_arn
}

module "ecr" {
  source = "../templates/ecr"

  name              = "${var.environment}-health-check"
  kms_key_arn       = module.app_key.key_arn
  allow_lambda_pull = true
  force_delete      = var.ecr_force_delete
}

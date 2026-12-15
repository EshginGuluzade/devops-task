module "app_key" {
  source = "../templates/kms"

  name                  = "${var.environment}-app"
  description           = "${var.environment} app data: DynamoDB, ECR and log groups"
  allow_cloudwatch_logs = true
}

module "table" {
  source = "../../templates/dynamodb"

  name                        = "${var.environment}-requests-db"
  kms_key_arn                 = var.kms_key_arn
  deletion_protection_enabled = var.table_deletion_protection
}

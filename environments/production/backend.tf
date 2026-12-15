terraform {
  backend "s3" {
    key          = "environments/production/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }
}

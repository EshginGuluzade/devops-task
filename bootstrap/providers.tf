terraform {

  # 1.17.1 was the version that I had before hcp security incident so probably better to keep it as it is.
  required_version = ">= 1.11, <= 1.17.1"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
terraform {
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
      Environment = local.environment
      ManagedBy   = "terraform"
      Owner       = "pipeline"
    }
  }
}

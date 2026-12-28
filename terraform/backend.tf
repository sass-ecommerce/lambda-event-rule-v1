terraform {
  # 1.10.0 rechaza los import con for_each de imports.tf (hashicorp/terraform#36119).
  required_version = ">= 1.10.1"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.68.0"
    }
  }

  backend "s3" {}
}

terraform {
  # Versiones mínimas para mantener el comportamiento reproducible.
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  # La región puede cambiarse desde terraform.tfvars.
  region = var.aws_region
}

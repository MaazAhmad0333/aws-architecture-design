terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Primary region: ap-south-1 (Page 2 -> Rule 1)
# Mandatory tags on all resources (Page 2 -> Rule 2)
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = "bootcamp"
      Owner   = var.owner_name
      Env     = "lab"
    }
  }
}

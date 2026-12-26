terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Primary region per assignment Rule 1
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

# IAM console sign-in (ConsoleLogin) events are logged in us-east-1 (global control plane)
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project = "bootcamp"
      Owner   = var.owner_name
      Env     = "lab"
    }
  }
}

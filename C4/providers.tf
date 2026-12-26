terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
}
provider "aws" {
  region = var.aws_region
  default_tags {
    tags = { Project = "bootcamp", Owner = var.owner_name, Env = "lab" }
  }
}
provider "aws" {
  alias  = "singapore"
  region = "ap-southeast-1"
  default_tags {
    tags = { Project = "bootcamp", Owner = var.owner_name, Env = "lab" }
  }
}

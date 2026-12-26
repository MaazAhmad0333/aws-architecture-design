variable "aws_region" {
  description = "Primary AWS region (Page 2 -> Rule 1)"
  type        = string
  default     = "ap-south-1"
}

variable "owner_name" {
  description = "Owner tag value (Page 2 -> Rule 2)"
  type        = string
  default     = "maazahmad"
}

variable "create_test_ec2" {
  description = "Set true to launch 1 temporary t3.micro to prove IMDSv2 temporary credentials on EC2"
  type        = bool
  default     = true
}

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

variable "vpc_cidr" {
  description = "Mumbai dev VPC CIDR from N1 (Page 10)"
  type        = string
  default     = "10.0.0.0/16"
}

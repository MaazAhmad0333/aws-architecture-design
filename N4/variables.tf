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

variable "blocked_cidr" {
  description = "Attacking range to block via NACL (Page 12 -> N4)"
  type        = string
  default     = "203.0.113.0/24"
}

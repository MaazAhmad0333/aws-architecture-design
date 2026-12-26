variable "aws_region" {
  description = "Primary AWS region (Rule 1 requires ap-south-1)."
  type        = string
  default     = "ap-south-1"
}

variable "owner_name" {
  description = "Value for the required Owner tag."
  type        = string
}

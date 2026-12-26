variable "aws_region" {
  description = "Primary AWS region (Page 2 -> Rule 1)"
  type        = string
  default     = "ap-south-1"
}

variable "owner_name" {
  description = "Your first name for the Owner tag (Page 2 -> Rule 2)"
  type        = string
  default     = "maazahmad"
}

variable "offboard_contractor" {
  description = "Flip to true to offboard the contractor (removes access key) while keeping their workload role working"
  type        = bool
  default     = false
}

variable "shrink_policy" {
  description = "Flip to true after access review to shrink the overly-broad policy to least-privilege"
  type        = bool
  default     = false
}

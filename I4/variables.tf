variable "aws_region" {
  description = "Primary AWS region (Page 2 -> Rule 1)"
  type        = string
  default     = "ap-south-1"
}

variable "owner_name" {
  description = "Your first name for the Owner tag (Page 2 -> Rule 2)"
  type        = string
  default     = "faizan"
}

variable "partner_account_id" {
  description = "Your friend's 12-digit AWS Account ID (Page 7 -> I4)"
  type        = string
}

variable "external_id" {
  description = "Shared secret ExternalId to stop the Confused Deputy attack (Page 7 -> I4 -> Constraint 2)"
  type        = string
  default     = "rahbar-vendor-secret-2026"
}

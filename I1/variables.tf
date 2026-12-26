variable "aws_region" {
  description = "Primary AWS region (Rule 1 requires ap-south-1)."
  type        = string
  default     = "ap-south-1"
}

variable "owner_name" {
  description = "Value for the required Owner tag."
  type        = string
}

variable "alert_email" {
  description = "Email address for root sign-in alerts and monthly budget alerts."
  type        = string
}

variable "budget_limit_usd" {
  description = "Monthly budget threshold in USD (first 2 AWS Budgets are free)."
  type        = number
  default     = 5
}

variable "password_max_age_days" {
  description = "0 = do not force periodic rotation (NIST SP 800-63B guidance)."
  type        = number
  default     = 0
}

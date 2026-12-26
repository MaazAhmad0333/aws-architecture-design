variable "aws_region" {
  type = string
  default = "ap-south-1"
}
variable "owner_name" {
  type = string
  default = "maazahmad"
}
variable "release_version" {
  description = "Change this single variable (v1 -> v2 -> v1) to release or roll back"
  type        = string
  default     = "v1"
}

variable "aws_region" {
  type = string
  default = "ap-south-1"
}
variable "owner_name" {
  type = string
  default = "maazahmad"
}
variable "db_iops" {
  type = number
  default = 12000
}
variable "db_throughput" {
  type = number
  default = 400
}
variable "db_size_gb" {
  type = number
  default = 200
}

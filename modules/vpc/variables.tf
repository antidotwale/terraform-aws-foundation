variable "name" {
  type        = string
  description = "Name prefix for every resource in the VPC."
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
}

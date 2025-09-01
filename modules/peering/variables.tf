variable "vpc_a_id" {
  description = "VPC ID for Cluster A"
  type        = string
}

variable "vpc_b_id" {
  description = "VPC ID for Cluster B"
  type        = string
}

variable "vpc_a_cidr" {
  description = "CIDR for Cluster A VPC"
  type        = string
}

variable "vpc_b_cidr" {
  description = "CIDR for Cluster B VPC"
  type        = string
}

variable "route_table_a_id" {
  description = "Route table ID for Cluster A"
  type        = string
}

variable "route_table_b_id" {
  description = "Route table ID for Cluster B"
  type        = string
}
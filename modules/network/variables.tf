variable "region" {
  description = "AWS region"
  type        = string
}

variable "cluster_a_cidr" {
  description = "CIDR for Cluster A VPC"
  type        = string
}

variable "cluster_b_cidr" {
  description = "CIDR for Cluster B VPC"
  type        = string
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
}
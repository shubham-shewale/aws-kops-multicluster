variable "region" {
  description = "AWS region"
  type        = string
}

variable "cluster_a_name" {
  description = "Name for Cluster A"
  type        = string
}

variable "cluster_b_name" {
  description = "Name for Cluster B"
  type        = string
}

variable "vpc_a_id" {
  description = "VPC ID for Cluster A"
  type        = string
}

variable "vpc_b_id" {
  description = "VPC ID for Cluster B"
  type        = string
}

variable "subnet_a_id" {
  description = "Subnet ID for Cluster A"
  type        = string
}

variable "subnet_b_id" {
  description = "Subnet ID for Cluster B"
  type        = string
}

variable "s3_bucket_name" {
  description = "S3 bucket for kOps state"
  type        = string
}

variable "iam_role_name" {
  description = "IAM role name for kOps"
  type        = string
}